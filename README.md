# AuraRetail Data Engineering Pipeline & Data Quality Agent Skill

A hands-on, data-engineering-focused extension of **Google Code Vipassana Season 17 - Skill Ville, Project 1**. It demonstrates a retail batch data pipeline using Python and BigQuery, a synthetic churn classification baseline, and a reusable AI-assisted data quality validation skill.

**Author:** Manasa Vannam

## Original contribution

The original AuraRetail lab provides synthetic retail data and analytical workflows. This extension packages previously manual validation tasks as a configuration-driven Agent Skill, including:

- required-column, row-count, primary-key and foreign-key validation;
- missing-value, numerical and categorical-domain checks;
- explicit PASS, FAIL, WARN and INFO classifications;
- machine-readable JSON reports and failure exit codes;
- positive and negative tests using temporary copies of the synthetic data;
- agent instructions that explain how to execute the validator, interpret findings and recommend remediation.

The validator and tests run locally; no Google Cloud credentials, paid services or external AI API are required to execute them.

## Architecture

```mermaid
flowchart TD
    A[Five synthetic retail CSVs] --> B[Python profiling and cleaning exploration]
    A --> C[BigQuery raw tables]
    A --> V[Configurable data quality validator]
    R[Validation rules JSON] --> V
    S[Agent SKILL.md] --> V
    V --> T[JSON quality reports and tests]
    C --> D[SQL reconciliation and integrity checks]
    D --> E[Customer-360 view]
    D --> F[Daily regional revenue view]
    E --> G[CSV export to Colab]
    F --> G
    G --> H[Synthetic churn baseline]
```

## Data and validated results

The source dataset is synthetic and was generated with the upstream generator using 5,000 customers and seed 42.

| Source table | Rows |
| --- | ---: |
| customers | 5,000 |
| orders | 29,300 |
| support_tickets | 2,493 |
| web_events | 43,614 |
| marketing_campaigns | 6 |
| **Total** | **80,413** |

The BigQuery pipeline loads the five tables with explicit schemas, validates the ingested data, and creates two logical analytical views. The Customer-360 transformation aggregates activity before joining to preserve one row per customer. The clean revenue rule excludes adjusted orders and negative net amounts.

| Verified analytical output | Result |
| --- | ---: |
| Customer-360 records | 5,000 |
| Customer-360 columns | 25 |
| Daily regional revenue records | 1,415 |
| Daily regional revenue columns | 4 |
| Source order count represented | 29,300 |
| Clean revenue in both exported views | USD 5,320,722.41 |
| Revenue difference between exported views | USD 0.00 |
| Duplicate customer IDs / date-region pairs | 0 |

This is a learning dataset, not real business or customer information.

## Agent Skill: auraretail-data-quality

The skill lives at `.agents/skills/auraretail-data-quality/`. Its instructions tell a coding agent how to run the validator and interpret the JSON report.

### Quick start - run the skill locally

Use Python 3.10 or newer (the validator was also independently executed under Python 3.12.16 and pandas 2.2.3). From the repository root, install the dependencies:

```bash
python -m pip install -r requirements.txt
```

Run the validation engine against the included synthetic reference files:

```bash
python .agents/skills/auraretail-data-quality/scripts/validate_data.py --data-dir data/raw --report reports/data_quality_report.json
```

The default expected row counts correspond to the included reference dataset. For another batch with the same schema, create a separate configuration with verified expected counts and use the `--rules` argument. If a count is genuinely unknown, omit that table's `expected_rows` setting so it is reported as informational rather than asserted. Do not change rules just to obtain passing results.

### Use in an AI coding workspace

Open the repository in an agent-capable coding workspace. If necessary, explicitly ask the assistant to read `.agents/skills/auraretail-data-quality/SKILL.md`. For example:

> Follow the auraretail-data-quality skill instructions to validate the CSVs in data/raw. Run the included validator, inspect the generated JSON report, and explain its findings and recommendations without changing any raw data.

The skill has been demonstrated by an AI assistant following the instructions and executing the packaged script in a separate local environment. Automatic skill discovery depends on the host workspace.

### Verified quality results

| Result | Number of checks |
| --- | ---: |
| PASS | 28 |
| FAIL | 0 |
| WARN | 4 |
| INFO | 1 |
| **Total** | **33** |

Overall status: **PASS_WITH_WARNINGS**. This means no critical failure was detected; warnings still require review.

| Finding | Affected rows | Status | Recommendation |
| --- | ---: | --- | --- |
| Missing age band | 194 | WARN | Represent explicitly as Unknown in analytics. |
| Missing campaign ID | 2,132 | INFO | Preserve missingness; an optional blank reference is not automatically invalid. |
| Missing CSAT score | 154 | WARN | Document imputation assumptions or a missingness indicator. |
| Negative gross amount | 78 | WARN | Investigate; retain source rows. |
| Negative net amount | 78 | WARN | Investigate and exclude invalid amounts from clean revenue. |

The two negative-amount counts may refer to the same affected orders and must not be summed as distinct incidents without a row-level overlap check.

### Automated tests

```bash
python tests/test_validation.py --data-dir data/raw
```

Three automated scenarios were executed successfully:

1. Original reference data returns PASS_WITH_WARNINGS, with no critical failures.
2. Temporary corrupted data triggers three critical failures: duplicate order ID, invalid customer reference, invalid churn label.
3. A temporary dataset missing a required column triggers a schema failure.

The independent demonstration regenerated the same JSON reports as the original run and verified that the five raw CSV files were byte-for-byte unchanged. Expected validation failures return exit code 1; the reference validation returns 0.

## Baseline machine learning

The exported Customer-360 view supports a reproducible downstream classification example in the Colab notebook. The model excludes the customer identifier, uses a stratified 80/20 split with random seed 42, standardizes numerical features, one-hot encodes categorical features, and trains Logistic Regression with balanced class weights. The preprocessing pipeline is fitted only on the training set.

| Metric | Test result |
| --- | ---: |
| Majority-class baseline accuracy | 80.70% |
| Model accuracy | 83.10% |
| Churn precision | 54.23% |
| Churn recall | 79.79% |
| Churn F1-score | 64.57% |
| ROC-AUC | 0.8754 |

Test confusion matrix (rows: actual; columns: predicted): `[[677, 130], [39, 154]]`.

The dataset contains 965 synthetic churned and 4,035 non-churned customers. The churn label is constructed from synthetic behavioural drivers with stochastic variation, not independently observed future churn. These results are a classification demonstration, not evidence of real-world forecasting or causal performance.

## Repository layout

```text
.
├── .agents/skills/auraretail-data-quality/
│   ├── SKILL.md
│   ├── references/validation_rules.json
│   └── scripts/validate_data.py
├── data/
│   ├── raw/                  # Five source CSVs
│   └── processed/            # Two analytical CSV exports
├── notebooks/               # Colab implementation and learning notes
├── sql/                     # BigQuery validation, transformation and export queries
├── reports/                 # Quality reports, test reports, model metrics
├── tests/test_validation.py
├── README.md
├── requirements.txt
├── .gitignore
├── LICENSE
└── NOTICE
```

## Reproducing the cloud and notebook workflows

The SQL files are examples of the implementation carried out in the project's BigQuery dataset, `auraretail_ds`. To reproduce cloud execution, use your own Google Cloud project, dataset and appropriate region; replace the recorded project ID `skill-ville-auraretail` and dataset name as needed. Review schemas, storage and query costs before running any cloud services. Cloud billing for the original learning project was disabled after the results and evidence were exported.

The notebook documents the chronological Colab workflow, including generation, profiling, ingestion, transformations, exports, model training and agent-skill development. It may contain Colab-specific paths, upload cells and historical setup steps; adjust file paths to the included datasets when rerunning in a new environment. Running the local validation skill and tests does not require running the notebook or provisioning BigQuery.

## Scope and limitations

- The default rules are tailored to the reference retail schema, not a generic validator for every dataset.
- The quality report is diagnostic; it does not automatically repair or delete source records.
- The two analytical views follow the upstream feature and revenue definitions, including their stated defaults and snapshot assumptions.
- This is a data-engineering-focused adaptation: the full original live Gemini Data Science Agent, BigQuery ML, BigFrames and Apache Spark walkthrough was not executed.
- This is an independent learning contribution, not an official Google product or certification.

## Acknowledgments and license

This project extends [Abirami Sukumaran's original Project 1 — Gemini Data Science Agent](https://github.com/AbiramiSukumaran/project-01-data-science-agent) at revision [6bd729a7e64f7354564255a8cd546d906e4eb69c](https://github.com/AbiramiSukumaran/project-01-data-science-agent/tree/6bd729a7e64f7354564255a8cd546d906e4eb69c), part of the [Code Vipassana Skill Ville](https://codevipassana.dev) initiative.

The upstream project is Copyright 2026 Abirami Sukumaran, licensed under the Apache License, Version 2.0. The adapted SQL view definitions and generated synthetic data originate from that lab; the configurable data-quality engine, automated tests, agent workflow, documented cloud implementation and local classification example constitute the extension described here.

This repository uses Apache-2.0; see [LICENSE](LICENSE) and [NOTICE](NOTICE) for attribution.
