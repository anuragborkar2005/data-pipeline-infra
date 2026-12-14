output "vpc_id" {
  description = "ID of the data platform VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the data platform VPC"
  value       = aws_vpc.main.cidr_block
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = [for az in local.azs : aws_subnet.private[az].id]
}

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = [for az in local.azs : aws_subnet.public[az].id]
}
