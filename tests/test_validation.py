
# Automated tests for the AuraRetail validation engine.
# All deliberate data corruption happens in temporary copies.

import argparse
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import pandas as pd


# Locate the project and validator script
project_root = Path(__file__).resolve().parents[1]

validator = (
    project_root / ".agents" / "skills"
    / "auraretail-data-quality"
    / "scripts" / "validate_data.py"
)

reports_dir = project_root / "reports"


def run_validator(data_dir, report_name):
    """Execute the validator and retrieve its report."""

    report_path = reports_dir / report_name

    result = subprocess.run(
        [
            sys.executable,
            str(validator),
            "--data-dir", str(data_dir),
            "--report", str(report_path)
        ],
        capture_output=True,
        text=True
    )

    if not report_path.is_file():
        raise RuntimeError(result.stderr)

    report = json.loads(
        report_path.read_text(encoding="utf-8")
    )

    return result.returncode, report


def failed_checks(report):
    """Return the names of critical validation failures."""

    return {
        (check["table"], check["check"])
        for check in report["checks"]
        if check["status"] == "FAIL"
    }


def main(source_dir):

    # Test 1: Original reference dataset
    code, report = run_validator(
        source_dir,
        "baseline_test_report.json"
    )

    assert code == 0
    assert report["overall_status"] == "PASS_WITH_WARNINGS"
    assert report["summary"]["FAIL"] == 0

    print("TEST 1 PASSED: Original dataset validation")

    # Create isolated temporary copies for failure testing
    with tempfile.TemporaryDirectory() as temp:

        corrupted_dir = Path(temp) / "corrupted_data"

        shutil.copytree(source_dir, corrupted_dir)

        # Inject duplicate order ID and an invalid customer ID
        orders_path = corrupted_dir / "orders.csv"

        orders = pd.read_csv(orders_path, dtype="string")

        orders.loc[1, "order_id"] = orders.loc[0, "order_id"]
        orders.loc[0, "customer_id"] = "INVALID_CUSTOMER"

        orders.to_csv(orders_path, index=False)

        # Inject an invalid churn label
        customers_path = corrupted_dir / "customers.csv"

        customers = pd.read_csv(
            customers_path,
            dtype="string"
        )

        customers.loc[0, "churned"] = "2"
        customers.to_csv(customers_path, index=False)

        # Test 2: Corrupted records must trigger failures
        code, report = run_validator(
            corrupted_dir,
            "corrupted_data_test_report.json"
        )

        expected_failures = {
            ("orders", "duplicate_primary_keys"),
            ("orders", "invalid_reference_to_customers"),
            ("customers", "invalid_domain_churned")
        }

        assert code == 1
        assert report["overall_status"] == "FAIL"
        assert expected_failures.issubset(
            failed_checks(report)
        )

        print("TEST 2 PASSED: Corrupted records detected")

        # Create a fresh copy for schema validation testing
        schema_dir = Path(temp) / "invalid_schema"

        shutil.copytree(source_dir, schema_dir)

        schema_orders = pd.read_csv(
            schema_dir / "orders.csv",
            dtype="string"
        )

        # Remove a required field from the temporary copy
        schema_orders.drop(
            columns=["quantity"]
        ).to_csv(
            schema_dir / "orders.csv",
            index=False
        )

        # Test 3: Missing required schema column
        code, report = run_validator(
            schema_dir,
            "schema_failure_test_report.json"
        )

        assert code == 1
        assert (
            "orders", "missing_required_columns"
        ) in failed_checks(report)

        print("TEST 3 PASSED: Missing schema column detected")

    print("\nALL AUTOMATED TESTS PASSED.")
    print("Original source datasets were not modified.")


if __name__ == "__main__":

    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--data-dir",
        type=Path,
        required=True
    )

    args = parser.parse_args()

    main(args.data_dir)
