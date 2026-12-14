# Observability & Cost Guardrails Module (`modules/observability`)

Provisions operational alerting, encrypted logging, pipeline freshness monitoring, and monthly cost budgets.

## Architecture Role

A data pipeline without alerts silently drops data or burns budget. This module monitors **data freshness** (Firehose `DeliveryToS3.DataFreshness > 900s`), routes **failure notifications** via SNS, encrypts **CloudWatch Logs** with KMS, and enforces a **monthly AWS Budget** alert at 80% spend.

## What It Creates

- `aws_sns_topic.alerts` + `aws_sns_topic_policy.alerts` (allows `events.amazonaws.com` and `cloudwatch.amazonaws.com` to publish)
- `aws_sns_topic_subscription.email` (`count = var.alert_email != "" ? 1 : 0`)
- `aws_cloudwatch_log_group.pipeline` (KMS-encrypted, 30-day retention)
- `aws_cloudwatch_metric_alarm.firehose_age`
- `aws_budgets_budget.data_platform` (monthly cost alert at 80% actual spend)

## Key Terraform Patterns Used

- **Conditional resource with `count`**: Skips creating the email subscription when `alert_email` is empty (useful in `dev` or automated tests).
- **KMS-encrypted CloudWatch Logs**: Requires the KMS key policy (configured in `envs/*/main.tf`) to grant `logs.<region>.amazonaws.com` access.

## Inputs

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `name_prefix` | `string` | — | Prefix applied to observability resources |
| `kms_key_arn` | `string` | — | KMS key ARN for CloudWatch log encryption |
| `firehose_name` | `string` | — | Firehose delivery stream name to monitor |
| `alert_email` | `string` | `""` | Email for SNS alerts (optional) |
| `budget_email` | `string` | `"data-leads@acme.com"` | Email for AWS Budgets notifications |
| `monthly_budget_usd` | `string` | `"2000"` | Monthly cost limit in USD |
| `log_retention_days` | `number` | `30` | CloudWatch log retention in days |
| `tags` | `map(string)` | `{}` | Tags applied to observability resources |

## Outputs

| Name | Description |
| :--- | :--- |
| `alerts_topic_arn` | ARN of the SNS alerts topic |
| `log_group_name` | Name of the pipeline CloudWatch log group |
