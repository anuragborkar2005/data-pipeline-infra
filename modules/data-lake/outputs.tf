output "bucket_arns" {
  description = "Map of zone name to S3 bucket ARN"
  value       = { for k, b in aws_s3_bucket.this : k => b.arn }
}

output "bucket_ids" {
  description = "Map of zone name to S3 bucket ID"
  value       = { for k, b in aws_s3_bucket.this : k => b.id }
}
