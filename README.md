# Terraform for Data Engineers — Capstone Data Platform

Production-style event analytics data platform on AWS targeting **Terraform 1.5+** (`>= 1.5.0`) and **AWS Provider 6.x** (`~> 6.0`).

## Architecture

```
Producers --> Kinesis Stream --> Firehose --> S3 raw
                                                |
                          EventBridge (object created / nightly schedule)
                                                v
                              Step Functions --> Lambda validate --> Glue ETL
                                                                       |
                                                                       v
                                         S3 curated (Parquet) --> Glue Catalog
                                                 |                      |
                                              Athena             Redshift Serverless
                          CloudWatch alarms --> SNS --> on-call email
```

## Repository Layout

- `bootstrap/` — Remote state S3 bucket, DynamoDB lock table, and GitHub OIDC deploy role (apply once).
- `modules/`
  - `network/` — VPC, public/private subnets across 3 AZs, IGW, NAT gateway(s), and S3 Gateway endpoint.
  - `data-lake/` — Medallion S3 buckets (`raw`, `curated`, `analytics`) with KMS encryption, versioning, public access blocks, and lifecycle tiering.
  - `streaming/` — Kinesis Data Stream (`ON_DEMAND`) and Firehose delivery stream to `raw`.
  - `glue-etl/` — Glue Catalog database, crawler, PySpark ETL job, and nightly trigger.
  - `warehouse/` — Athena workgroup (100 GB scan cutoff, KMS encrypted) and Redshift Serverless namespace/workgroup.
  - `orchestration/` — Validation Lambda, Step Functions ETL state machine, and EventBridge rules.
  - `observability/` — CloudWatch log group, Firehose freshness alarm, Step Functions failure rule, SNS topic, and monthly AWS Budget.
- `envs/dev/` & `envs/prod/` — Environment root modules with isolated state backends and `terraform.tfvars`.
- `jobs/clean_events.py` — PySpark Glue ETL script.
- `lambda/validate/app.py` — Lambda event/object validation handler.
- `policy/lake.rego` — Conftest/OPA policies for plan JSON validation (Terraform 1.5 compatible).
- `tests/data_platform.tftest.hcl` — Native Terraform test suite (for Terraform >= 1.6).

## Build Order

1. **Bootstrap**:
   ```bash
   cd bootstrap
   terraform init
   terraform apply
   ```
2. **Deploy `dev`**:
   Update `envs/dev/backend.tf` with your state bucket name, then:
   ```bash
   cd envs/dev
   terraform init
   terraform plan -out=tfplan
   terraform apply tfplan
   ```
3. **Policy check (Terraform 1.5+)**:
   ```bash
   terraform show -json tfplan > plan.json
   conftest test plan.json --policy ../../policy/
   ```
4. **Promote to `prod`**: Open a PR to `main` so GitHub Actions plans and applies via OIDC with manual approval on `production`.

> **Cost Warning**: NAT Gateways and Redshift Serverless incur charges when active. In `dev`, a single NAT Gateway is used and Redshift Serverless can be toggled with `enable_redshift = false` when not actively testing. Always run `terraform destroy` in sandbox environments when finished.
