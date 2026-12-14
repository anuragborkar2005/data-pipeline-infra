variable "name_prefix" {
  type        = string
  description = "Prefix applied to data lake bucket names"
}

variable "zones" {
  type        = set(string)
  description = "Medallion data lake zones"
  default     = ["raw", "curated", "analytics"]
}

variable "kms_key_arn" {
  type        = string
  description = "KMS key ARN used for S3 server-side encryption"
}

variable "force_destroy" {
  type        = bool
  description = "Allow destroying non-empty buckets (use true only in dev/sandbox)"
  default     = false
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to data lake buckets"
  default     = {}
}
