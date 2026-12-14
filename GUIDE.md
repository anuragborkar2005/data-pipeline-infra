# Data Pipeline Infrastructure Guide (Terraform 1.5 + AWS Provider 6.0)

This guide teaches you how to **architect and build production-grade data pipeline infrastructure** using Terraform. Every concept maps directly to working code in this repository.

---

## 1. How a Data Architect Thinks About Infrastructure

When designing a cloud data platform, split your architecture into **6 clear layers**. Each layer has its own module in `modules/` so you can reason about security, cost, and blast radius independently:

```
+-------------------------------------------------------------------+
| 6. Observability & Cost Guardrails (modules/observability)        |
|    CloudWatch Logs, Firehose Freshness Alarm, SNS, AWS Budgets    |
+-------------------------------------------------------------------+
| 5. Orchestration (modules/orchestration)                          |
|    EventBridge (S3 events + cron) -> Step Functions -> Lambda     |
+-------------------------------------------------------------------+
| 4. Warehouse & Query (modules/warehouse)                          |
|    Athena Workgroup (100 GB cap) + Redshift Serverless (private)  |
+-------------------------------------------------------------------+
| 3. Processing & Catalog (modules/glue-etl)                        |
|    Glue Catalog DB, Glue Crawler, PySpark Glue 4.0 ETL Job        |
+-------------------------------------------------------------------+
| 2. Ingestion & Storage (modules/streaming + modules/data-lake)    |
|    Kinesis (ON_DEMAND) -> Firehose (GZIP) -> S3 raw/curated/anlyt |
+-------------------------------------------------------------------+
| 1. Foundation (modules/network + KMS in envs/*)                   |
|    VPC, Private Subnets, NAT, S3 Gateway Endpoint, KMS Key        |
+-------------------------------------------------------------------+
```

---

## 2. Step-by-Step Build & Learning Order

### Step 0: Learn the Basics in `./`
Before deploying the full platform, read the beginner files in the root folder:
- [providers.tf](providers.tf) — Terraform version pinning (`>= 1.5.0`) and AWS provider (`~> 6.0`).
- [variables.tf](variables.tf) & [terraform.tfvars](terraform.tfvars) — Input validation, types (`set`, `map`, `bool`), and sensitive variables.
- [main.tf](main.tf) — `data` sources, `locals`, `for_each` vs `count`, and `for` expressions.
- [outputs.tf](outputs.tf) — Exposing computed values.

### Step 1: Bootstrap Remote State (`bootstrap/`)
Never store team state on your laptop. Apply [bootstrap/main.tf](bootstrap/main.tf) **once** to create:
- An encrypted, versioned, private **S3 bucket** for `terraform.tfstate`.
- A **DynamoDB table** (`LockID`) for state locking (required on Terraform 1.5).
- A **GitHub OIDC provider & IAM role** so CI/CD never stores long-lived AWS access keys.

### Step 2: Study Each Module
Read each module's `README.md` alongside its `main.tf` to see how Terraform patterns solve real data engineering problems:

1. **[modules/network/README.md](modules/network/README.md)** — Private networking, `cidrsubnet()`, S3 Gateway endpoints (free private S3 traffic), and `single_nat_gateway` cost control.
2. **[modules/data-lake/README.md](modules/data-lake/README.md)** — Medallion S3 buckets (`raw`, `curated`, `analytics`), `bucket_key_enabled`, lifecycle tiering (`STANDARD_IA` → `GLACIER`), and EventBridge notifications.
3. **[modules/streaming/README.md](modules/streaming/README.md)** — `ON_DEMAND` Kinesis, Firehose buffering/GZIP compression (solving the small-files problem), and least-privilege IAM.
4. **[modules/glue-etl/README.md](modules/glue-etl/README.md)** — Glue Catalog, `filemd5()` script sync, PySpark job arguments, and `lifecycle { precondition }` guardrails.
5. **[modules/warehouse/README.md](modules/warehouse/README.md)** — Athena query scan limits (`100 GB`), `check` blocks for encryption assertions, and Redshift Serverless with `manage_admin_password = true`.
6. **[modules/orchestration/README.md](modules/orchestration/README.md)** — Packaging Lambda with `archive_file`, Step Functions `.sync` Glue integration, retries/catches, and EventBridge schedules.
7. **[modules/observability/README.md](modules/observability/README.md)** — Freshness alarms, failure routing, KMS-encrypted logs, and monthly AWS Budgets.

### Step 3: Wire Environments (`envs/dev/` & `envs/prod/`)
Compare [envs/dev/terraform.tfvars](envs/dev/terraform.tfvars) and [envs/prod/terraform.tfvars](envs/prod/terraform.tfvars):
- **`dev`**: `single_nat_gateway = true`, `force_destroy = true`, `glue_workers = 2`, `enable_redshift = false`, `$500` budget.
- **`prod`**: `single_nat_gateway = false` (HA NAT per AZ), `force_destroy = false`, `glue_workers = 10`, `enable_redshift = true` (`32` RPUs), `$2000` budget.

Both environments run the **exact same module code**—only the inputs and remote state keys differ.

---

## 3. Architectural Best Practices Checklist

- **Never put data in Terraform**: Terraform creates buckets, tables, and jobs; Firehose/Glue/Airflow move the data.
- **Encrypt everything at rest**: Pass a single KMS key ARN across S3, Kinesis, Firehose, Glue, Athena, Redshift, and CloudWatch Logs.
- **Keep secrets out of `.tf` and state**: Use `manage_master_user_password = true` (Redshift/RDS) and OIDC in CI/CD ([.github/workflows/terraform.yml](.github/workflows/terraform.yml)).
- **Enforce guardrails in code**:
  - Terraform `validation` / `precondition` / `check` blocks catch misconfigurations early.
  - [policy/lake.rego](policy/lake.rego) validates `terraform show -json tfplan` with Conftest on Terraform 1.5.
- **Control cloud spend**:
  - Use `aws_vpc_endpoint` (S3 Gateway) so Glue/Lambda/Redshift don't pay NAT Gateway data processing fees for S3 reads/writes.
  - Set `bytes_scanned_cutoff_per_query` on Athena workgroups.
  - Toggle off idle Redshift Serverless in `dev` (`enable_redshift = false`) and run `terraform destroy` when finished learning.
