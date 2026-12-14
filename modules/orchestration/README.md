# Orchestration Module (`modules/orchestration`)

Provisions event-driven data validation (**Lambda + EventBridge**) and scheduled batch orchestration (**Step Functions**).

## Architecture Role

1. **Real-time check**: Whenever a file lands in `raw`, EventBridge invokes the `validate` Lambda ([lambda/validate/app.py](../../lambda/validate/app.py)) to catch empty/corrupt objects immediately.
2. **Nightly batch**: At `03:00 UTC`, EventBridge starts the Step Functions state machine (`Validate` → `RunGlue` `.sync` → `Done` or `NotifyFailure` → SNS).

## What It Creates

- `aws_security_group.lambda`, `aws_iam_role.lambda`, `aws_lambda_function.validate` (Python 3.12, VPC-attached)
- `aws_cloudwatch_event_rule.raw_object_created` + target + `aws_lambda_permission.events`
- `aws_iam_role.sfn` + `aws_sfn_state_machine.etl`
- `aws_cloudwatch_event_rule.nightly_etl` (`cron(0 3 * * ? *)`) + target + `events_sfn` role
- `aws_cloudwatch_event_rule.sfn_failed` → SNS topic

## Key Terraform Patterns Used

- **`data "archive_file"` + `source_code_hash`**: Automatically zips `lambda/validate/` and triggers Lambda redeployment when Python code changes.
- **`jsonencode()` for Step Functions ASL**: Lets you inject Terraform resource ARNs (`aws_lambda_function.validate.arn`, `var.glue_job_name`, `var.alerts_topic_arn`) directly into the state machine definition with compile-time reference checking.

## Inputs

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `name_prefix` | `string` | — | Prefix applied to orchestration resources |
| `vpc_id` | `string` | — | VPC ID for the validation Lambda |
| `subnet_ids` | `list(string)` | — | Private subnet IDs for the validation Lambda |
| `raw_bucket` | `string` | — | ID of the `raw` S3 bucket |
| `curated_bucket` | `string` | — | ID of the `curated` S3 bucket |
| `kms_key_arn` | `string` | — | KMS key ARN for S3 decryption |
| `glue_job_name` | `string` | — | Name of the Glue ETL job |
| `glue_job_arn` | `string` | — | ARN of the Glue ETL job |
| `alerts_topic_arn` | `string` | — | SNS topic ARN for failure notifications |
| `lambda_source_dir` | `string` | — | Local directory containing `app.py` |
| `tags` | `map(string)` | `{}` | Tags applied to orchestration resources |

## Outputs

| Name | Description |
| :--- | :--- |
| `lambda_function_arn` | ARN of the validation Lambda function |
| `state_machine_arn` | ARN of the ETL Step Functions state machine |
