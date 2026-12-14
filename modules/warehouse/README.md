# Warehouse & Query Module (`modules/warehouse`)

Provisions **Amazon Athena** for serverless ad-hoc SQL over S3 and **Redshift Serverless** for BI/warehouse workloads.

## Architecture Role

Analysts query `curated` Parquet tables via Athena (pay-per-TB scanned, protected by a **100 GB per-query scan cutoff**) or load/federate data in Redshift Serverless inside private subnets.

## What It Creates

- `aws_athena_workgroup.analytics` (enforced configuration, KMS-encrypted results in `analytics/athena-results/`, 100 GB scan limit)
- `check "athena_workgroup_encrypted"` (Terraform 1.5 continuous assertion)
- Optional Redshift Serverless (`count = var.enable_redshift ? 1 : 0`):
  - `aws_security_group.redshift` (port `5439` via `dynamic "ingress"`)
  - `aws_iam_role.redshift_s3` (read-only access to `curated` and `analytics`)
  - `aws_redshiftserverless_namespace.dw` (`manage_admin_password = true`)
  - `aws_redshiftserverless_workgroup.dw` (`publicly_accessible = false`)

## Key Terraform Patterns Used

- **`manage_admin_password = true`**: AWS generates and stores the Redshift admin password in Secrets Manager, keeping secrets out of `.tf` files and Terraform state.
- **`check` block (Terraform 1.5)**: Asserts that Athena result encryption is always configured without blocking applies on non-critical checks.
- **`dynamic "ingress"`**: Generates security group rules from `var.redshift_ingress_cidrs`.
- **Cost toggle (`enable_redshift`)**: Lets `dev` disable Redshift Serverless when idle.

## Inputs

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `name_prefix` | `string` | — | Prefix applied to warehouse resources |
| `vpc_id` | `string` | — | VPC ID for Redshift Serverless |
| `subnet_ids` | `list(string)` | — | Private subnet IDs for Redshift Serverless |
| `curated_bucket` | `string` | — | ID of the `curated` S3 bucket |
| `analytics_bucket` | `string` | — | ID of the `analytics` S3 bucket |
| `kms_key_arn` | `string` | — | KMS key ARN for Athena and Redshift |
| `enable_redshift` | `bool` | `true` | Provision Redshift Serverless (`false` saves cost in dev) |
| `redshift_base_capacity` | `number` | `32` | Base capacity in RPUs |
| `redshift_ingress_cidrs` | `list(string)` | `["10.20.0.0/16"]` | CIDRs allowed on port `5439` |
| `tags` | `map(string)` | `{}` | Tags applied to warehouse resources |

## Outputs

| Name | Description |
| :--- | :--- |
| `athena_workgroup_name` | Name of the analytics Athena workgroup |
| `redshift_namespace_name` | Redshift Serverless namespace name (`null` if disabled) |
| `redshift_workgroup_name` | Redshift Serverless workgroup name (`null` if disabled) |
| `redshift_endpoint` | Redshift Serverless endpoint (`null` if disabled) |
