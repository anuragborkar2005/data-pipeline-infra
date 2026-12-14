resource "aws_glue_catalog_database" "curated" {
  name = "${replace(var.name_prefix, "-", "_")}_curated"
}

data "aws_iam_policy_document" "glue_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["glue.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "glue" {
  name               = "${var.name_prefix}-glue"
  assume_role_policy = data.aws_iam_policy_document.glue_assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

data "aws_iam_policy_document" "glue_lake" {
  statement {
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = [
      "arn:aws:s3:::${var.raw_bucket}/*",
      "arn:aws:s3:::${var.curated_bucket}/*",
      "arn:aws:s3:::${var.analytics_bucket}/*",
    ]
  }

  statement {
    actions = ["s3:ListBucket"]
    resources = [
      "arn:aws:s3:::${var.raw_bucket}",
      "arn:aws:s3:::${var.curated_bucket}",
      "arn:aws:s3:::${var.analytics_bucket}",
    ]
  }

  statement {
    actions = [
      "kms:Decrypt",
      "kms:GenerateDataKey",
    ]
    resources = [var.kms_key_arn]
  }
}

resource "aws_iam_role_policy" "glue_lake" {
  name   = "lake-access"
  role   = aws_iam_role.glue.id
  policy = data.aws_iam_policy_document.glue_lake.json
}

resource "aws_s3_object" "etl_script" {
  bucket = var.analytics_bucket
  key    = "glue-scripts/clean_events.py"
  source = var.script_source_path
  etag   = filemd5(var.script_source_path)
  tags   = var.tags
}

resource "aws_glue_crawler" "curated_events" {
  name          = "${var.name_prefix}-curated-events"
  database_name = aws_glue_catalog_database.curated.name
  role          = aws_iam_role.glue.arn
  schedule      = "cron(30 3 * * ? *)"

  s3_target {
    path = "s3://${var.curated_bucket}/events/"
  }

  schema_change_policy {
    update_behavior = "UPDATE_IN_DATABASE"
    delete_behavior = "LOG"
  }

  tags = var.tags
}

resource "aws_glue_job" "clean_events" {
  name              = "${var.name_prefix}-clean-events"
  role_arn          = aws_iam_role.glue.arn
  glue_version      = "4.0"
  worker_type       = "G.1X"
  number_of_workers = var.workers
  timeout           = 120
  max_retries       = 1

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_object.etl_script.bucket}/${aws_s3_object.etl_script.key}"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-metrics"                   = "true"
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-glue-datacatalog"          = "true"
    "--TempDir"                          = "s3://${var.analytics_bucket}/glue-tmp/"
    "--source_path"                      = "s3://${var.raw_bucket}/events/"
    "--target_path"                      = "s3://${var.curated_bucket}/events/"
    "--database_name"                    = aws_glue_catalog_database.curated.name
  }

  lifecycle {
    precondition {
      condition     = var.environment != "prod" || var.workers >= 5
      error_message = "Production Glue jobs need at least 5 workers."
    }
  }

  tags = var.tags
}

resource "aws_glue_trigger" "nightly" {
  count    = var.enable_scheduled_trigger ? 1 : 0
  name     = "${var.name_prefix}-nightly"
  type     = "SCHEDULED"
  schedule = "cron(0 3 * * ? *)"

  actions {
    job_name = aws_glue_job.clean_events.name
  }

  tags = var.tags
}
