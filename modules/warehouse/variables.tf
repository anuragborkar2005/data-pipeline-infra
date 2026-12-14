variable "name_prefix" {
  type        = string
  description = "Prefix applied to warehouse resource names"
}

variable "vpc_id" {
  type        = string
  description = "VPC ID for Redshift Serverless"
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs for Redshift Serverless"
}

variable "curated_bucket" {
  type        = string
  description = "ID of the curated S3 bucket"
}

variable "analytics_bucket" {
  type        = string
  description = "ID of the analytics S3 bucket (stores Athena query results)"
}

variable "kms_key_arn" {
  type        = string
  description = "KMS key ARN for Athena results and Redshift Serverless"
}

variable "enable_redshift" {
  type        = bool
  description = "Whether to provision Redshift Serverless (disable in dev when idle to save cost)"
  default     = true
}

variable "redshift_base_capacity" {
  type        = number
  description = "Base capacity in RPUs for Redshift Serverless workgroup"
  default     = 32
}

variable "redshift_ingress_cidrs" {
  type        = list(string)
  description = "CIDR blocks allowed to connect to Redshift Serverless on port 5439"
  default     = ["10.20.0.0/16"]
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to warehouse resources"
  default     = {}
}
