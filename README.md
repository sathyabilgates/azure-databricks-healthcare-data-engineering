# Healthcare Data Engineering | Azure Databricks

An end-to-end personal data engineering project using synthetic healthcare data. The pipeline demonstrates ingestion from Azure Data Lake Storage, PySpark-based data quality checks, Delta Lake storage organized into Bronze, Silver and Gold layers, and delivery of validated data to Azure SQL Database through JDBC.

## Architecture

![Healthcare data engineering pipeline](docs/architecture.png)

The original input contains 100 synthetic doctor records. For the data quality exercise, controlled defects and an exact duplicate are introduced in memory, producing 101 records in the practice Bronze layer. In production, the Bronze layer normally preserves the unmodified source.

## Technology stack

| Component | Technology |
|---|---|
| Source storage | Azure Data Lake Storage Gen2 |
| Processing | Azure Databricks, Apache Spark, PySpark |
| Storage and catalog | Delta Lake, Unity Catalog |
| Relational target | Azure SQL Database, JDBC |
| Target verification | SQL Server Management Studio (SSMS) |

## Pipeline implementation

1. **Ingestion and profiling:** Read the CSV into a Spark DataFrame; inspect schema, row count, missing values and duplicates.
2. **Synthetic data quality exercise:** Introduce controlled nulls, invalid email, inconsistent formatting, negative numeric values and an exact duplicate.
3. **Cleaning:** Remove duplicates using a business key and window functions, trim whitespace, normalize casing and standardize repeated spaces.
4. **Validation:** Evaluate business rules using PySpark expressions and assign rejection reasons to invalid records.
5. **Medallion storage:** Persist the practice Bronze data, accepted Silver data, rejection dataset and specialization-level Gold metrics as Delta tables.
6. **SQL delivery:** Load Silver and Gold datasets into Azure SQL Database using an encrypted JDBC connection. Validate target counts and aggregate totals.

### Data quality rules

| Field | Practice validation |
|---|---|
| Doctor ID | Positive, non-null business key |
| Doctor name | Required, non-blank |
| Email | Required; basic email pattern |
| Gender | Normalized to the two values used in this synthetic dataset |
| Experience years | Non-null and non-negative |
| Consultation fee | Non-null and non-negative |
| Joining date | Must not be in the future when present |

The email pattern checks formatting, not mailbox existence. Invalid doctor names are rejected rather than filled with fabricated names.

## Verified practice results

The exported CSV files were checked for row counts, exact duplicates, Silver business-key uniqueness and the Gold total.

| Measure | Count |
|---|---:|
| Original source (recorded during practice) | 100 |
| Simulated Bronze records | 101 |
| Accepted Silver records | 96 |
| Rejected records | 4 |
| Exact duplicates removed | 1 |
| Gold specialization groups | 10 |
| Sum of Gold doctor counts | 96 |

**Reconciliation:** 101 = 96 accepted + 4 rejected + 1 duplicate.

The rejected dataset includes missing doctor name, invalid email, invalid experience and invalid consultation fee. The Silver export contains 96 distinct doctor IDs.

## Delta tables and SQL targets

| Layer | Delta table | Azure SQL target |
|---|---|---|
| Bronze | `bronze_doctors` | — |
| Silver | `silver_doctors` | `dbo.doctors_cleaned` |
| Rejections | `rejected_doctors` | — |
| Gold | `gold_doctor_summary` | `dbo.doctors_summary` |

Gold metrics include the count of doctors, average consultation fee and average experience for each specialization.

## Repository structure

Place the supplied files in the following layout. The original source CSV must be supplied separately from the local backup.

```text
azure-databricks-healthcare-data-engineering/
├── notebooks/
│   └── healthcare_data_cleaning_github.ipynb
├── data/
│   ├── doctors.csv
│   ├── bronze_doctors.csv
│   ├── silver_doctors.csv
│   ├── gold_doctor_summary.csv
│   └── rejected_doctors.csv
├── docs/
│   └── architecture.png
└── README.md
```

## Run the project

1. Create or use an authorized Azure Databricks workspace and compute resource.
2. Upload the synthetic input CSV to an ADLS Gen2 container and configure an authorized external location.
3. Import the sanitized notebook from `notebooks/`.
4. Configure the ADLS path in the first cell and use a dedicated practice schema in the current catalog. Run the profiling, cleaning, validation and Delta table cells.
5. Review the reconciliation results. Existing Delta tables are skipped; use a fresh schema for a new dataset.
6. To load Azure SQL, configure a permitted SQL server, database and login. Explicitly enable the optional SQL export in the setup cell and use a password prompt or secure secret management. The target table existence check prevents a routine accidental append to existing tables.
7. Run the final SQL target checks.

The sanitized notebook was checked for Python syntax and cleared outputs, but was not executed against a live replacement Azure workspace. Cloud permissions and configuration must be supplied by the runner.

## Target validation

Run the following in SSMS against the configured Azure SQL database after a successful load.

```sql
SELECT COUNT(*) AS silver_count
FROM dbo.doctors_cleaned;

SELECT COUNT(*) AS gold_count
FROM dbo.doctors_summary;

SELECT SUM(TOTAL_DOCTORS) AS total_doctors
FROM dbo.doctors_summary;

SELECT DOCTOR_ID, COUNT(*) AS record_count
FROM dbo.doctors_cleaned
GROUP BY DOCTOR_ID
HAVING COUNT(*) > 1;
```

Expected practice results: Silver 96, Gold 10, total doctors 96 and no duplicate doctor IDs.

## Troubleshooting and security

During implementation, the Spark JDBC connection failed while SSMS retained access. A TCP connectivity test confirmed port 1433 was reachable; a separate Microsoft SQL Python driver exposed a login failure. After addressing SQL credentials, the user confirmed JDBC loading was successful.

- Keep encryption and certificate validation enabled.
- Use scoped permissions and approved outbound network access; never open the SQL firewall to all addresses.
- Do not commit passwords, tokens, actual storage account identifiers, workspace outputs or personal healthcare records.
- Use synthetic data only. Rotate exposed credentials and remove secrets from exported notebooks before publishing.

## Scope and future improvements

This is a batch-learning project, not a production clinical system. The practice uses inferred CSV types and a small synthetic dataset. A production implementation would define an explicit schema, use deterministic CDC tie-breakers, include stricter validation and audit logging, implement transactional incremental upserts, and schedule and monitor the pipeline.
