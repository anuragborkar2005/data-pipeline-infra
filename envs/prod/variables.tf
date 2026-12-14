variable "project_name" {
  type        = string
  description = "Project name used in resource naming"
  default     = "acme"
}

variable "environment" {
  type        = string
  description = "Deployment environment"
  default     = "dev"

  validation {
    condition     = contains(["dev", "stg", "prod"], var.environment)
    error_message = "environment must be dev, stg, or prod."
  }
}

variable "aws_region" {
  type        = string
  description = "AWS region"
  default     = "us-east-1"
}

variable "vpc_cidr" {
  type        = string
  description = "VPC CIDR block"
  default     = "10.20.0.0/16"
}

variable "single_nat_gateway" {
  type        = bool
  description = "Use a single NAT Gateway to reduce cost in non-prod"
  default     = true
}

variable "force_destroy" {
  type        = bool
  description = "Allow destroying non-empty S3 buckets"
  default     = true
}

variable "glue_workers" {
  type        = number
  description = "Number of Glue workers"
  default     = 2
}

variable "enable_redshift" {
  type        = bool
  description = "Enable Redshift Serverless workgroup"
  default     = false
}

variable "redshift_base_capacity" {
  type        = number
  description = "Base capacity in RPUs for Redshift Serverless"
  default     = 8
}

variable "alert_email" {
  type        = string
  description = "Email for operational alerts"
  default     = ""
}

variable "budget_email" {
  type        = string
  description = "Email for budget alerts"
  default     = "data-leads@acme.com"
}

variable "monthly_budget_usd" {
  type        = string
  description = "Monthly cost budget in USD"
  default     = "500"
}

variable "tags" {
  type        = map(string)
  description = "Additional tags"
  default     = {}
}
