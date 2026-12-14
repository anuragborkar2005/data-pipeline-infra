output "lambda_function_arn" {
  description = "ARN of the validation Lambda function"
  value       = aws_lambda_function.validate.arn
}

output "state_machine_arn" {
  description = "ARN of the ETL Step Functions state machine"
  value       = aws_sfn_state_machine.etl.arn
}
