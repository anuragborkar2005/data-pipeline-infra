# Streaming Ingestion Module (`modules/streaming`)

Provisions a KMS-encrypted Kinesis Data Stream and an Amazon Data Firehose delivery stream that batches and compresses events into the `raw` S3 zone.

## Architecture Role

Producers push JSON clickstream events into **Kinesis Data Streams** (`ON_DEMAND`), which buffers them for up to `retention_hours` (default 48h). **Firehose** reads from Kinesis, buffers up to `64 MB` or `300 seconds`, compresses with `GZIP`, and writes date-partitioned files (`events/dt=yyyy-MM-dd/`) into S3 `raw`.

> **Why Firehose?** Writing 1 KB events directly to S3 creates millions of tiny files that cripple Spark and Athena performance. Firehose solves the small-files problem automatically.

## What It Creates

- `aws_kinesis_stream.events` (`ON_DEMAND` mode, KMS encrypted)
- `aws_iam_role.firehose` + least-privilege `aws_iam_role_policy.firehose`
- `aws_kinesis_firehose_delivery_stream.to_raw` (`extended_s3` destination with error prefix)

## Key Terraform Patterns Used

- **`data "aws_iam_policy_document"`**: Builds least-privilege IAM policies cleanly without hand-written JSON strings.
- **Explicit `depends_on`**: Firehose validates IAM permissions on creation, so `depends_on = [aws_iam_role_policy.firehose]` prevents race conditions.

## Inputs

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `name_prefix` | `string` | — | Prefix applied to streaming resource names |
| `raw_bucket_arn` | `string` | — | ARN of the `raw` S3 bucket |
| `kms_key_arn` | `string` | — | KMS key ARN for Kinesis and Firehose S3 encryption |
| `retention_hours` | `number` | `48` | Kinesis stream retention period in hours |
| `buffering_size_mb` | `number` | `64` | Firehose buffer size in MB |
| `buffering_interval_seconds` | `number` | `300` | Firehose buffer interval in seconds |
| `tags` | `map(string)` | `{}` | Tags applied to streaming resources |

## Outputs

| Name | Description |
| :--- | :--- |
| `stream_name` | Name of the Kinesis Data Stream |
| `stream_arn` | ARN of the Kinesis Data Stream |
| `firehose_name` | Name of the Firehose delivery stream |
| `firehose_arn` | ARN of the Firehose delivery stream |

## Testing Ingestion

```bash
aws kinesis put-record \
  --stream-name <stream_name> \
  --partition-key "user-1" \
  --data '{"event_id":"e1","user_id":"u1","event_ts":"2026-12-14T10:00:00Z"}'
```
