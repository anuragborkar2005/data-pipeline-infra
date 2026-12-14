resource "aws_athena_workgroup" "analytics" {
  name = "${var.name_prefix}-analytics"

  configuration {
    enforce_workgroup_configuration    = true
    publish_cloudwatch_metrics_enabled = true
    bytes_scanned_cutoff_per_query     = 107374182400 # 100 GB cost guardrail

    result_configuration {
      output_location = "s3://${var.analytics_bucket}/athena-results/"

      encryption_configuration {
        encryption_option = "SSE_KMS"
        kms_key_arn       = var.kms_key_arn
      }
    }
  }

  tags = var.tags
}

check "athena_workgroup_encrypted" {
  assert {
    condition     = length(aws_athena_workgroup.analytics.configuration) > 0 && length(aws_athena_workgroup.analytics.configuration[0].result_configuration) > 0 && length(aws_athena_workgroup.analytics.configuration[0].result_configuration[0].encryption_configuration) > 0
    error_message = "Athena results must be encrypted."
  }
}

resource "aws_security_group" "redshift" {
  count       = var.enable_redshift ? 1 : 0
  name        = "${var.name_prefix}-redshift-sg"
  description = "Security group for Redshift Serverless workgroup"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = var.redshift_ingress_cidrs
    content {
      from_port   = 5439
      to_port     = 5439
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.tags
}

data "aws_iam_policy_document" "redshift_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["redshift.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "redshift_s3" {
  count              = var.enable_redshift ? 1 : 0
  name               = "${var.name_prefix}-redshift-s3"
  assume_role_policy = data.aws_iam_policy_document.redshift_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "redshift_s3" {
  statement {
    actions = [
      "s3:GetObject",
      "s3:ListBucket",
    ]
    resources = [
      "arn:aws:s3:::${var.curated_bucket}",
      "arn:aws:s3:::${var.curated_bucket}/*",
      "arn:aws:s3:::${var.analytics_bucket}",
      "arn:aws:s3:::${var.analytics_bucket}/*",
    ]
  }

  statement {
    actions   = ["kms:Decrypt"]
    resources = [var.kms_key_arn]
  }
}

resource "aws_iam_role_policy" "redshift_s3" {
  count  = var.enable_redshift ? 1 : 0
  name   = "lake-read"
  role   = aws_iam_role.redshift_s3[0].id
  policy = data.aws_iam_policy_document.redshift_s3.json
}

resource "aws_redshiftserverless_namespace" "dw" {
  count                 = var.enable_redshift ? 1 : 0
  namespace_name        = "${var.name_prefix}-dw"
  db_name               = "analytics"
  admin_username        = "dw_admin"
  manage_admin_password = true
  kms_key_id            = var.kms_key_arn
  iam_roles             = [aws_iam_role.redshift_s3[0].arn]
  tags                  = var.tags
}

resource "aws_redshiftserverless_workgroup" "dw" {
  count               = var.enable_redshift ? 1 : 0
  namespace_name      = aws_redshiftserverless_namespace.dw[0].namespace_name
  workgroup_name      = "${var.name_prefix}-dw"
  base_capacity       = var.redshift_base_capacity
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.redshift[0].id]
  publicly_accessible = false
  tags                = var.tags
}
