---
name: auraretail-data-quality
description: Validate AuraRetail-style retail CSV datasets using configurable schema, record-count, primary-key, foreign-key, missing-value, numerical and categorical-domain checks. Use when assessing data quality, validating batch ingestion, troubleshooting retail datasets or preparing analytical data for downstream machine learning.
---

# AuraRetail Data Quality Validation Agent Skill

## Objective

Automate repeatable data quality validation and interpret
the resulting findings without modifying source datasets.

## Required Inputs

A directory containing the following CSV files:

- customers.csv
- orders.csv
- support_tickets.csv
- web_events.csv
- marketing_campaigns.csv

Use references/validation_rules.json for schema definitions,
expected record counts and validation rules.

The default record counts describe the original
5,000-customer AuraRetail reference dataset.

For other datasets using the same supported structure,
verify the expected counts and create a separate rules
configuration when necessary. Do not change validation
rules merely to force passing results.

## Execution Workflow

1. Identify the directory containing the source CSV files.
2. Verify that Python and pandas are available.
3. Review the validation rules.
4. Execute the bundled validation script from the repository root.
5. Inspect the generated JSON report.
6. Summarise the findings and recommend appropriate remediation.

Run:

```bash
python .agents/skills/auraretail-data-quality/scripts/validate_data.py \
  --data-dir /path/to/csv_files \
  --report reports/data_quality_report.json
```

Use the --rules argument when a separate configuration is required.

## Status Interpretation

- PASS: The validation requirement is satisfied.
- FAIL: A critical validation requirement is violated.
- WARN: A data quality issue requires investigation.
- INFO: A non-critical informational observation.

An overall PASS_WITH_WARNINGS indicates that there are no
critical failures, but unresolved quality issues remain.

Treat exit code 1 and a FAIL report as a validation failure.
Inspect the report before suggesting further processing.

Treat missing reports or unexpected execution errors as
tool failures rather than successful validations.

## Business Rules

- Customer and transaction identifiers must be unique.
- Mandatory foreign keys must reference existing records.
- Missing campaign IDs are permitted.
- Missing age bands and CSAT scores require explicit handling.
- Negative order amounts require investigation.
- Adjusted orders must be interpreted using rev_adj_flg.
- Churn labels must contain only 0 or 1.

## Recommended Actions

For missing age bands, recommend an explicit Unknown category.

For missing campaign IDs, preserve the distinction between
missing and recorded campaign references.

For missing CSAT scores, recommend appropriate imputation
with documented assumptions or a missingness indicator.

For negative order amounts, recommend investigation and
exclusion from clean revenue when the business rules require it.

For duplicate identifiers, orphan records or invalid labels,
recommend resolving the integrity problem before downstream use.

## Output Format

Provide:

1. Overall validation status.
2. Counts of PASS, FAIL, WARN and INFO checks.
3. Detected quality issues and affected record counts.
4. Recommended next actions.
5. Location of the generated JSON report.

Clearly separate verified execution results from assumptions.

## Safety and Reproducibility

- Never modify or delete raw source CSV files.
- Never silently discard invalid records.
- Preserve previous reports when required.
- Do not require cloud credentials or paid Google Cloud services.
- Do not report skipped or unexecuted checks as passed.
- Escalate unresolved critical integrity failures.
