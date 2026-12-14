variable "name_prefix" {
  type        = string
  description = "Prefix applied to streaming resource names"
}

variable "raw_bucket_arn" {
  type        = string
  description = "ARN of the raw S3 bucket where Firehose delivers events"
}

variable "kms_key_arn" {
  type        = string
  description = "KMS key ARN for encrypting Kinesis stream and Firehose S3 objects"
}

variable "retention_hours" {
  type        = number
  description = "Kinesis stream retention period in hours"
  default     = 48
}

variable "buffering_size_mb" {
  type        = number
  description = "Firehose buffer size in MB"
  default     = 64
}

variable "buffering_interval_seconds" {
  type        = number
  description = "Firehose buffer interval in seconds"
  default     = 300
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to streaming resources"
  default     = {}
}
