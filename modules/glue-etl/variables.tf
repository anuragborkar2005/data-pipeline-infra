variable "name_prefix" {
  type        = string
  description = "Prefix applied to Glue ETL resource names"
}

variable "environment" {
  type        = string
  description = "Deployment environment (used for production guardrails)"
}

variable "raw_bucket" {
  type        = string
  description = "ID of the raw S3 bucket"
}

variable "curated_bucket" {
  type        = string
  description = "ID of the curated S3 bucket"
}

variable "analytics_bucket" {
  type        = string
  description = "ID of the analytics S3 bucket (stores Glue scripts and temp files)"
}

variable "kms_key_arn" {
  type        = string
  description = "KMS key ARN for encrypting Glue data and S3 access"
}

variable "workers" {
  type        = number
  description = "Number of Glue DPUs/workers"
  default     = 2
}

variable "script_source_path" {
  type        = string
  description = "Local filesystem path to the Glue PySpark script"
}

variable "enable_scheduled_trigger" {
  type        = bool
  description = "Whether to enable Glue's own nightly scheduled trigger (disable if Step Functions orchestrates runs)"
  default     = false
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to Glue ETL resources"
  default     = {}
}
