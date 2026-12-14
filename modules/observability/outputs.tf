output "alerts_topic_arn" {
  description = "ARN of the SNS alerts topic"
  value       = aws_sns_topic.alerts.arn
}

output "log_group_name" {
  description = "Name of the pipeline CloudWatch log group"
  value       = aws_cloudwatch_log_group.pipeline.name
}
