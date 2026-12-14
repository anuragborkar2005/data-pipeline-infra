# Glue ETL & Catalog Module (`modules/glue-etl`)

Provisions the Glue Data Catalog database, PySpark Glue 4.0 ETL job, S3 script artifact, Glue Crawler, and optional scheduled trigger.

## Architecture Role

Reads raw GZIP JSON from `raw/events/`, cleans and deduplicates records using PySpark ([jobs/clean_events.py](../../jobs/clean_events.py)), and writes date-partitioned **Parquet** into `curated/events/`. The Glue Crawler registers partitions in the **Glue Catalog** so Athena and Redshift can query them.

## What It Creates

- `aws_glue_catalog_database.curated`
- `aws_iam_role.glue` + `AWSGlueServiceRole` + scoped `lake-access` policy (S3 + KMS)
- `aws_s3_object.etl_script` (uploads `clean_events.py` to `analytics/glue-scripts/`)
- `aws_glue_crawler.curated_events` (runs daily at 03:30 UTC)
- `aws_glue_job.clean_events` (Glue `4.0`, `G.1X` workers, 120m timeout)
- `aws_glue_trigger.nightly` (optional via `enable_scheduled_trigger`)

## Key Terraform Patterns Used

- **`filemd5(var.script_source_path)`**: Updates the S3 script object automatically whenever your local PySpark script changes.
- **`lifecycle { precondition }`**: Enforces that production (`environment == "prod"`) uses at least `5` Glue workers, catching misconfigurations at `terraform plan` time.

## Inputs

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `name_prefix` | `string` | — | Prefix applied to Glue resource names |
| `environment` | `string` | — | Deployment environment (`dev`, `stg`, `prod`) |
| `raw_bucket` | `string` | — | ID of the `raw` S3 bucket |
| `curated_bucket` | `string` | — | ID of the `curated` S3 bucket |
| `analytics_bucket` | `string` | — | ID of the `analytics` S3 bucket |
| `kms_key_arn` | `string` | — | KMS key ARN for S3 access |
| `workers` | `number` | `2` | Number of Glue `G.1X` workers (`>= 5` in `prod`) |
| `script_source_path` | `string` | — | Local path to `clean_events.py` |
| `enable_scheduled_trigger` | `bool` | `false` | Enable Glue's own trigger (false when Step Functions orchestrates) |
| `tags` | `map(string)` | `{}` | Tags applied to Glue resources |

## Outputs

| Name | Description |
| :--- | :--- |
| `database_name` | Name of the curated Glue Catalog database |
| `job_name` | Name of the Glue ETL job |
| `job_arn` | ARN of the Glue ETL job |
| `crawler_name` | Name of the Glue crawler |
| `glue_role_arn` | ARN of the Glue IAM role |
