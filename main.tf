# Uncomment to enable remote S3 state after running bootstrap/
# terraform {
#   backend "s3" {
#     bucket         = "acme-terraform-state"
#     key            = "data-platform/dev/terraform.tfstate"
#     region         = "ap-south-1"
#     encrypt        = true
#     dynamodb_table = "acme-terraform-locks"
#   }
# }

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

data "aws_vpc" "main" {
  tags = {
    Name = "shared-vpc"
  }
}

locals {
  account_id  = data.aws_caller_identity.current.account_id
  region      = data.aws_region.current.region
  name_prefix = "acme-${var.project_name}-${var.environment}"

  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Team        = "data-engineering"
  })

  upper_zones  = [for z in var.zones : upper(z)]
  zone_arn_map = { for k, b in aws_s3_bucket.lake : k => b.arn }
  big_only     = [for n in var.numbers : n if n > 10]
  retention    = var.environment == "prod" ? 365 : 30
}

resource "aws_s3_bucket" "raw" {
  bucket = "${local.name_prefix}-data-application-2026"

  tags = merge(local.common_tags, {
    Layer = "raw"
  })
}

resource "aws_dynamodb_table" "locks" {
  name         = "acme-terraform-locks"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }
}

resource "aws_s3_bucket" "lake" {
  for_each = var.zones
  bucket   = "acme-${var.environment}-lake-${each.key}"

  tags = merge(local.common_tags, {
    Layer = each.key
  })
}

resource "aws_kinesis_stream" "optional" {
  count = var.enable_streaming ? 1 : 0
  name  = "${local.name_prefix}-events"

  stream_mode_details {
    stream_mode = "ON_DEMAND"
  }
}
