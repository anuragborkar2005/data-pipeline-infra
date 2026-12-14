output "athena_workgroup_name" {
  description = "Name of the analytics Athena workgroup"
  value       = aws_athena_workgroup.analytics.name
}

output "redshift_namespace_name" {
  description = "Redshift Serverless namespace name (null if disabled)"
  value       = var.enable_redshift ? aws_redshiftserverless_namespace.dw[0].namespace_name : null
}

output "redshift_workgroup_name" {
  description = "Redshift Serverless workgroup name (null if disabled)"
  value       = var.enable_redshift ? aws_redshiftserverless_workgroup.dw[0].workgroup_name : null
}

output "redshift_endpoint" {
  description = "Redshift Serverless endpoint address (null if disabled)"
  value       = var.enable_redshift ? try(aws_redshiftserverless_workgroup.dw[0].endpoint[0].address, null) : null
}
