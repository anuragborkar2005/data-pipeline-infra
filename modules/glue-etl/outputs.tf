output "database_name" {
  description = "Name of the curated Glue Catalog database"
  value       = aws_glue_catalog_database.curated.name
}

output "job_name" {
  description = "Name of the Glue ETL job"
  value       = aws_glue_job.clean_events.name
}

output "job_arn" {
  description = "ARN of the Glue ETL job"
  value       = aws_glue_job.clean_events.arn
}

output "crawler_name" {
  description = "Name of the Glue crawler"
  value       = aws_glue_crawler.curated_events.name
}

output "glue_role_arn" {
  description = "ARN of the Glue IAM role"
  value       = aws_iam_role.glue.arn
}
