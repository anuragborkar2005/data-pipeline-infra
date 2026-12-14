data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id  = data.aws_caller_identity.current.account_id
  name_prefix = "${var.project_name}-${var.environment}-dp"
  common_tags = merge(var.tags, {
    Environment = var.environment
    Project     = "data-platform"
    ManagedBy   = "terraform"
    Team        = "data-engineering"
  })
}

data "aws_iam_policy_document" "kms_data" {
  statement {
    sid       = "EnableRootPermissions"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.account_id}:root"]
    }
  }

  statement {
    sid = "AllowCloudWatchLogs"
    actions = [
      "kms:Encrypt*",
      "kms:Decrypt*",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:Describe*",
    ]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["logs.${data.aws_region.current.region}.amazonaws.com"]
    }

    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${data.aws_region.current.region}:${local.account_id}:*"]
    }
  }
}

resource "aws_kms_key" "data" {
  description             = "${local.name_prefix} data platform key"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.kms_data.json
}

resource "aws_kms_alias" "data" {
  name          = "alias/${local.name_prefix}-data"
  target_key_id = aws_kms_key.data.key_id
}

module "network" {
  source             = "../../modules/network"
  name_prefix        = local.name_prefix
  vpc_cidr           = var.vpc_cidr
  single_nat_gateway = var.single_nat_gateway
  tags               = local.common_tags
}

module "lake" {
  source        = "../../modules/data-lake"
  name_prefix   = "${local.name_prefix}-${local.account_id}"
  kms_key_arn   = aws_kms_key.data.arn
  force_destroy = var.force_destroy
  tags          = local.common_tags
}

module "streaming" {
  source         = "../../modules/streaming"
  name_prefix    = local.name_prefix
  raw_bucket_arn = module.lake.bucket_arns["raw"]
  kms_key_arn    = aws_kms_key.data.arn
  tags           = local.common_tags
}

module "etl" {
  source             = "../../modules/glue-etl"
  name_prefix        = local.name_prefix
  environment        = var.environment
  raw_bucket         = module.lake.bucket_ids["raw"]
  curated_bucket     = module.lake.bucket_ids["curated"]
  analytics_bucket   = module.lake.bucket_ids["analytics"]
  kms_key_arn        = aws_kms_key.data.arn
  workers            = var.glue_workers
  script_source_path = "${path.module}/../../jobs/clean_events.py"
  tags               = local.common_tags
}

module "warehouse" {
  source                 = "../../modules/warehouse"
  name_prefix            = local.name_prefix
  vpc_id                 = module.network.vpc_id
  subnet_ids             = module.network.private_subnet_ids
  curated_bucket         = module.lake.bucket_ids["curated"]
  analytics_bucket       = module.lake.bucket_ids["analytics"]
  kms_key_arn            = aws_kms_key.data.arn
  enable_redshift        = var.enable_redshift
  redshift_base_capacity = var.redshift_base_capacity
  redshift_ingress_cidrs = [module.network.vpc_cidr]
  tags                   = local.common_tags
}

module "observability" {
  source             = "../../modules/observability"
  name_prefix        = local.name_prefix
  kms_key_arn        = aws_kms_key.data.arn
  firehose_name      = module.streaming.firehose_name
  alert_email        = var.alert_email
  budget_email       = var.budget_email
  monthly_budget_usd = var.monthly_budget_usd
  tags               = local.common_tags
}

module "orchestration" {
  source            = "../../modules/orchestration"
  name_prefix       = local.name_prefix
  vpc_id            = module.network.vpc_id
  subnet_ids        = module.network.private_subnet_ids
  raw_bucket        = module.lake.bucket_ids["raw"]
  curated_bucket    = module.lake.bucket_ids["curated"]
  kms_key_arn       = aws_kms_key.data.arn
  glue_job_name     = module.etl.job_name
  glue_job_arn      = module.etl.job_arn
  alerts_topic_arn  = module.observability.alerts_topic_arn
  lambda_source_dir = "${path.module}/../../lambda/validate"
  tags              = local.common_tags
}
