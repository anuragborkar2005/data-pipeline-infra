output "stream_name" {
  description = "Name of the Kinesis Data Stream"
  value       = aws_kinesis_stream.events.name
}

output "stream_arn" {
  description = "ARN of the Kinesis Data Stream"
  value       = aws_kinesis_stream.events.arn
}

output "firehose_name" {
  description = "Name of the Firehose delivery stream"
  value       = aws_kinesis_firehose_delivery_stream.to_raw.name
}

output "firehose_arn" {
  description = "ARN of the Firehose delivery stream"
  value       = aws_kinesis_firehose_delivery_stream.to_raw.arn
}
