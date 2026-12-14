variable "project_name" {
  type        = string
  description = "Name of the project"
  default     = "data-platform"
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
  description = "AWS Region"
  default     = "ap-south-1"
}

variable "kinesis_shard" {
  type        = number
  description = "Number of Kinesis shards"
  default     = 2
}

variable "db_password" {
  type        = string
  description = "Database password (pass via TF_VAR_db_password)"
  sensitive   = true
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Additional resource tags"
  default     = {}
}

variable "zones" {
  type        = set(string)
  description = "Data lake medallion zones"
  default     = ["raw", "curated", "analytics"]
}

variable "enable_streaming" {
  description = "Enable or disable optional Kinesis streaming"
  type        = bool
  default     = false
}

variable "numbers" {
  type        = list(number)
  description = "Sample list for for-expression filtering"
  default     = [5, 12, 20, 3]
}
