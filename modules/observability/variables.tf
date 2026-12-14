variable "name_prefix" {
  type        = string
  description = "Prefix applied to observability resource names"
}

variable "kms_key_arn" {
  type        = string
  description = "KMS key ARN for encrypting CloudWatch log groups"
}

variable "firehose_name" {
  type        = string
  description = "Name of the Firehose delivery stream to monitor for data freshness"
}

variable "alert_email" {
  type        = string
  description = "Email address for SNS operational alerts (leave empty to skip email subscription)"
  default     = ""
}

variable "budget_email" {
  type        = string
  description = "Email address for AWS Budgets cost threshold notifications"
  default     = "data-leads@acme.com"
}

variable "monthly_budget_usd" {
  type        = string
  description = "Monthly cost budget limit in USD"
  default     = "2000"
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch log group retention in days"
  default     = 30
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to observability resources"
  default     = {}
}
