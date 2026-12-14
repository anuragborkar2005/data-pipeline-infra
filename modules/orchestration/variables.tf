variable "name_prefix" {
  type        = string
  description = "Prefix applied to orchestration resource names"
}

variable "vpc_id" {
  type        = string
  description = "VPC ID for the validation Lambda"
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs for the validation Lambda"
}

variable "raw_bucket" {
  type        = string
  description = "ID of the raw S3 bucket"
}

variable "curated_bucket" {
  type        = string
  description = "ID of the curated S3 bucket"
}

variable "kms_key_arn" {
  type        = string
  description = "KMS key ARN for S3 object access"
}

variable "glue_job_name" {
  type        = string
  description = "Name of the Glue ETL job to orchestrate"
}

variable "glue_job_arn" {
  type        = string
  description = "ARN of the Glue ETL job to orchestrate"
}

variable "alerts_topic_arn" {
  type        = string
  description = "SNS topic ARN for pipeline failure notifications"
}

variable "lambda_source_dir" {
  type        = string
  description = "Local directory containing the validation Lambda source code"
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to orchestration resources"
  default     = {}
}
