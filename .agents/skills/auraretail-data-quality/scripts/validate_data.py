
# Automated AuraRetail Data Quality Validation Engine
# Validates CSV inputs without modifying raw source data.

import argparse
import json
from pathlib import Path

import pandas as pd


def normalise(series):
    """Standardise blank and missing string values."""
    return series.str.strip().replace("", pd.NA)


def validate(data_dir, rules):
    """Run configured checks and return a quality report."""

    results = []
    frames = {}

    # Record each validation result consistently
    def record(table, check, actual, expected=0,
               severity="FAIL", note=""):

        if expected is None:
            status = "INFO"
        else:
            status = "PASS" if actual == expected else severity

        results.append({
            "table": table,
            "check": check,
            "actual": actual,
            "expected": expected,
            "status": status,
            "note": note
        })

    # Stage 1: File, schema and record count validation
    for table, config in rules["tables"].items():

        path = data_dir / f"{table}.csv"

        if not path.is_file():
            record(table, "missing_file", 1,
                   note=str(path))
            continue

        try:
            df = pd.read_csv(path, dtype="string")
        except Exception as error:
            record(table, "unreadable_file", 1,
                   note=str(error))
            continue

        record(
            table,
            "row_count",
            len(df),
            config.get("expected_rows")
        )

        missing_columns = [
            column for column in config["required_columns"]
            if column not in df.columns
        ]

        record(
            table,
            "missing_required_columns",
            len(missing_columns),
            note=", ".join(missing_columns)
        )

        # Skip downstream checks if the required schema is invalid
        if missing_columns:
            continue

        frames[table] = df

        # Stage 2: Primary key validation
        key = normalise(df[config["primary_key"]])

        record(
            table,
            "missing_primary_keys",
            int(key.isna().sum())
        )

        record(
            table,
            "duplicate_primary_keys",
            int(key.dropna().duplicated().sum())
        )

    # Stage 3: Foreign key validation
    for rule in rules["relationships"]:

        child = rule["child"]
        parent = rule["parent"]

        if child not in frames or parent not in frames:
            continue

        child_keys = normalise(
            frames[child][rule["column"]]
        )

        parent_keys = normalise(
            frames[parent][rule["parent_column"]]
        ).dropna()

        invalid = ~child_keys.isin(parent_keys)

        # Missing optional references are permitted
        if rule["optional"]:
            invalid = invalid & child_keys.notna()

        record(
            child,
            f"invalid_reference_to_{parent}",
            int(invalid.sum())
        )

    # Stage 4: Missing-value profiling
    for rule in rules["missing_checks"]:

        table = rule["table"]
        column = rule["column"]

        if table not in frames:
            continue

        missing = int(
            normalise(frames[table][column]).isna().sum()
        )

        record(
            table,
            f"missing_{column}",
            missing,
            expected=None if rule["severity"] == "INFO" else 0,
            severity=rule["severity"]
        )

    # Stage 5: Numerical value validation
    for rule in rules["negative_checks"]:

        table = rule["table"]
        column = rule["column"]

        if table not in frames:
            continue

        values = pd.to_numeric(
            frames[table][column],
            errors="coerce"
        )

        # Detect missing, non-numeric or infinite values
        invalid = (
            values.isna()
            | values.isin([float("inf"), float("-inf")])
        )

        record(
            table,
            f"invalid_numeric_{column}",
            int(invalid.sum())
        )

        # Flag negative values for review, without deleting data
        record(
            table,
            f"negative_{column}",
            int((values < 0).fillna(False).sum()),
            severity="WARN"
        )

    # Stage 6: Valid categorical domain checks
    for rule in rules["domain_checks"]:

        table = rule["table"]
        column = rule["column"]

        if table not in frames:
            continue

        values = normalise(frames[table][column])

        record(
            table,
            f"invalid_domain_{column}",
            int((~values.isin(rule["allowed"])).sum())
        )

    # Stage 7: Generate the final validation summary
    counts = {
        status: sum(r["status"] == status for r in results)
        for status in ["PASS", "FAIL", "WARN", "INFO"]
    }

    if counts["FAIL"] > 0:
        overall_status = "FAIL"
    elif counts["WARN"] > 0:
        overall_status = "PASS_WITH_WARNINGS"
    else:
        overall_status = "PASS"

    return {
        "overall_status": overall_status,
        "summary": counts,
        "checks": results
    }


if __name__ == "__main__":

    # Read input locations from command-line arguments
    parser = argparse.ArgumentParser(
        description="Automated AuraRetail data quality validator"
    )

    parser.add_argument("--data-dir", type=Path, required=True)

    parser.add_argument(
        "--rules",
        type=Path,
        default=(
            Path(__file__).resolve().parents[1]
            / "references"
            / "validation_rules.json"
        )
    )

    parser.add_argument("--report", type=Path, required=True)

    args = parser.parse_args()

    # Load validation configuration
    rules = json.loads(
        args.rules.read_text(encoding="utf-8")
    )

    # Execute all validation checks
    report = validate(args.data_dir, rules)

    # Write a machine-readable validation report
    args.report.parent.mkdir(parents=True, exist_ok=True)

    args.report.write_text(
        json.dumps(report, indent=4),
        encoding="utf-8"
    )

    # Display the final summary
    print("Overall status:", report["overall_status"])
    print(json.dumps(report["summary"], indent=2))

    print("\nQuality findings:")
    for check in report["checks"]:
        if check["status"] != "PASS":
            print(
                f'{check["status"]}: {check["table"]} | '
                f'{check["check"]} = {check["actual"]}'
            )

    print("\nReport saved to:", args.report)

    # Critical validation failures return a non-zero exit code
    raise SystemExit(
        1 if report["overall_status"] == "FAIL" else 0
    )
