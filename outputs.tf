output "account_id" {
  description = "Current AWS account ID"
  value       = local.account_id
}

output "region" {
  description = "Current AWS region"
  value       = local.region
}

output "raw_bucket_arn" {
  description = "ARN of the raw-zone bucket"
  value       = aws_s3_bucket.raw.arn
}

output "lake_arns" {
  description = "Map of data lake zone names to bucket ARNs"
  value       = local.zone_arn_map
}

output "upper_zones" {
  description = "Uppercase zone names"
  value       = local.upper_zones
}

output "big_only" {
  description = "Filtered numbers greater than 10"
  value       = local.big_only
}
