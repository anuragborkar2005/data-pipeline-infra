output "lake_bucket_ids" {
  description = "Data lake bucket IDs by zone"
  value       = module.lake.bucket_ids
}

output "kinesis_stream_name" {
  description = "Kinesis Data Stream name"
  value       = module.streaming.stream_name
}

output "glue_database_name" {
  description = "Glue Catalog database name"
  value       = module.etl.database_name
}

output "athena_workgroup_name" {
  description = "Athena analytics workgroup name"
  value       = module.warehouse.athena_workgroup_name
}

output "state_machine_arn" {
  description = "Step Functions ETL state machine ARN"
  value       = module.orchestration.state_machine_arn
}

output "alerts_topic_arn" {
  description = "SNS alerts topic ARN"
  value       = module.observability.alerts_topic_arn
}
