# Data Lake Module (`modules/data-lake`)

Creates the **Medallion Architecture** S3 buckets (`raw`, `curated`, `analytics`) with encryption, versioning, public access blocks, lifecycle tiering, and event notifications.

## Architecture Role

- **`raw` (Bronze)**: Immutable landing zone for Firehose/CDC data. Transitions to cheaper storage (`STANDARD_IA` → `GLACIER`) and emits EventBridge notifications when new objects arrive.
- **`curated` (Silver)**: Cleaned, deduplicated, partitioned Parquet/Iceberg tables written by Glue ETL.
- **`analytics` (Gold)**: Glue scripts, temporary Spark spill files, and Athena query results.

## What It Creates

- `aws_s3_bucket.this` (`for_each = var.zones`)
- `aws_s3_bucket_public_access_block.this` (all 4 public blocks enabled)
- `aws_s3_bucket_server_side_encryption_configuration.this` (`aws:kms` with `bucket_key_enabled = true`)
- `aws_s3_bucket_versioning.this` (`Enabled`)
- `aws_s3_bucket_lifecycle_configuration.raw` (30d `STANDARD_IA`, 180d `GLACIER`, 90d noncurrent expiration, 7d abort multipart)
- `aws_s3_bucket_notification.raw_events` (`eventbridge = true`)

## Key Terraform Patterns Used

- **`for_each` over a `set(string)`**: Keyed by zone name so removing or adding a zone never shifts indexes or destroys other buckets.
- **Resource chaining**: `for_each = aws_s3_bucket.this` attaches security/versioning configs to every bucket created above.
- **S3 Bucket Keys (`bucket_key_enabled = true`)**: Cuts KMS API costs dramatically for high-volume Spark/Athena workloads.

## Inputs

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `name_prefix` | `string` | — | Prefix applied to bucket names (include account ID for global uniqueness) |
| `zones` | `set(string)` | `["raw", "curated", "analytics"]` | Medallion data lake zones |
| `kms_key_arn` | `string` | — | KMS key ARN for S3 encryption |
| `force_destroy` | `bool` | `false` | Allow destroying non-empty buckets (`true` only in dev) |
| `tags` | `map(string)` | `{}` | Tags applied to buckets |

## Outputs

| Name | Description |
| :--- | :--- |
| `bucket_arns` | Map of zone name → S3 bucket ARN |
| `bucket_ids` | Map of zone name → S3 bucket ID/name |

## Usage

```hcl
module "lake" {
  source        = "../../modules/data-lake"
  name_prefix   = "${local.name_prefix}-${local.account_id}"
  kms_key_arn   = aws_kms_key.data.arn
  force_destroy = var.force_destroy
  tags          = local.common_tags
}
```
