variable "aws_region" {
  type        = string
  description = "AWS region for remote state and bootstrap resources"
  default     = "us-east-1"
}

variable "state_bucket_name" {
  type        = string
  description = "Globally unique S3 bucket name for Terraform state"
}

variable "lock_table_name" {
  type        = string
  description = "DynamoDB table name for Terraform state locking"
  default     = "acme-terraform-locks"
}

variable "github_repo" {
  type        = string
  description = "GitHub repository in owner/repo format allowed to assume the OIDC deploy role"
  default     = "acme/data-platform"
}

variable "tags" {
  type        = map(string)
  description = "Additional tags applied to bootstrap resources"
  default     = {}
}
