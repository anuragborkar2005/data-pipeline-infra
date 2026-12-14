resource "aws_security_group" "lambda" {
  name        = "${var.name_prefix}-validate-lambda-sg"
  description = "Security group for validation Lambda"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.tags
}

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = "${var.name_prefix}-validate-lambda"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "lambda_vpc" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

data "aws_iam_policy_document" "lambda_s3" {
  statement {
    actions = [
      "s3:GetObject",
      "s3:ListBucket",
    ]
    resources = [
      "arn:aws:s3:::${var.raw_bucket}",
      "arn:aws:s3:::${var.raw_bucket}/*",
    ]
  }

  statement {
    actions   = ["kms:Decrypt"]
    resources = [var.kms_key_arn]
  }
}

resource "aws_iam_role_policy" "lambda_s3" {
  name   = "raw-read"
  role   = aws_iam_role.lambda.id
  policy = data.aws_iam_policy_document.lambda_s3.json
}

data "archive_file" "lambda" {
  type        = "zip"
  source_dir  = var.lambda_source_dir
  output_path = "${path.module}/build/validate.zip"
}

resource "aws_lambda_function" "validate" {
  function_name    = "${var.name_prefix}-validate"
  role             = aws_iam_role.lambda.arn
  handler          = "app.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256
  timeout          = 120
  memory_size      = 512

  environment {
    variables = {
      RAW_BUCKET    = var.raw_bucket
      TARGET_BUCKET = var.curated_bucket
    }
  }

  vpc_config {
    subnet_ids         = var.subnet_ids
    security_group_ids = [aws_security_group.lambda.id]
  }

  tags = var.tags
}

resource "aws_cloudwatch_event_rule" "raw_object_created" {
  name = "${var.name_prefix}-raw-object-created"

  event_pattern = jsonencode({
    source        = ["aws.s3"]
    "detail-type" = ["Object Created"]
    detail = {
      bucket = {
        name = [var.raw_bucket]
      }
    }
  })

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "validate" {
  rule = aws_cloudwatch_event_rule.raw_object_created.name
  arn  = aws_lambda_function.validate.arn
}

resource "aws_lambda_permission" "events" {
  statement_id  = "AllowEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.validate.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.raw_object_created.arn
}

data "aws_iam_policy_document" "sfn_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["states.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "sfn" {
  name               = "${var.name_prefix}-sfn"
  assume_role_policy = data.aws_iam_policy_document.sfn_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "sfn_permissions" {
  statement {
    actions   = ["lambda:InvokeFunction"]
    resources = [aws_lambda_function.validate.arn]
  }

  statement {
    actions = [
      "glue:StartJobRun",
      "glue:GetJobRun",
      "glue:GetJobRuns",
      "glue:BatchStopJobRun",
    ]
    resources = [var.glue_job_arn]
  }

  statement {
    actions   = ["sns:Publish"]
    resources = [var.alerts_topic_arn]
  }
}

resource "aws_iam_role_policy" "sfn" {
  name   = "etl-orchestration"
  role   = aws_iam_role.sfn.id
  policy = data.aws_iam_policy_document.sfn_permissions.json
}

resource "aws_sfn_state_machine" "etl" {
  name     = "${var.name_prefix}-etl"
  role_arn = aws_iam_role.sfn.arn

  definition = jsonencode({
    Comment = "Validate raw data then run Glue ETL job"
    StartAt = "Validate"
    States = {
      Validate = {
        Type     = "Task"
        Resource = aws_lambda_function.validate.arn
        Next     = "RunGlue"
        Retry = [{
          ErrorEquals     = ["States.ALL"]
          MaxAttempts     = 2
          IntervalSeconds = 10
        }]
        Catch = [{
          ErrorEquals = ["States.ALL"]
          Next        = "NotifyFailure"
        }]
      }
      RunGlue = {
        Type     = "Task"
        Resource = "arn:aws:states:::glue:startJobRun.sync"
        Parameters = {
          JobName = var.glue_job_name
        }
        Next = "Done"
        Catch = [{
          ErrorEquals = ["States.ALL"]
          Next        = "NotifyFailure"
        }]
      }
      NotifyFailure = {
        Type     = "Task"
        Resource = "arn:aws:states:::sns:publish"
        Parameters = {
          TopicArn = var.alerts_topic_arn
          Message  = "ETL pipeline failed for ${var.name_prefix}"
        }
        End = true
      }
      Done = {
        Type = "Succeed"
      }
    }
  })

  tags = var.tags
}

data "aws_iam_policy_document" "events_sfn_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "events_sfn" {
  name               = "${var.name_prefix}-events-sfn"
  assume_role_policy = data.aws_iam_policy_document.events_sfn_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "events_sfn" {
  statement {
    actions   = ["states:StartExecution"]
    resources = [aws_sfn_state_machine.etl.arn]
  }
}

resource "aws_iam_role_policy" "events_sfn" {
  name   = "start-sfn"
  role   = aws_iam_role.events_sfn.id
  policy = data.aws_iam_policy_document.events_sfn.json
}

resource "aws_cloudwatch_event_rule" "nightly_etl" {
  name                = "${var.name_prefix}-nightly-etl"
  schedule_expression = "cron(0 3 * * ? *)"
  tags                = var.tags
}

resource "aws_cloudwatch_event_target" "nightly_etl" {
  rule     = aws_cloudwatch_event_rule.nightly_etl.name
  arn      = aws_sfn_state_machine.etl.arn
  role_arn = aws_iam_role.events_sfn.arn
}

resource "aws_cloudwatch_event_rule" "sfn_failed" {
  name = "${var.name_prefix}-sfn-failed"

  event_pattern = jsonencode({
    source        = ["aws.states"]
    "detail-type" = ["Step Functions Execution Status Change"]
    detail = {
      status          = ["FAILED", "TIMED_OUT"]
      stateMachineArn = [aws_sfn_state_machine.etl.arn]
    }
  })

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "sfn_failed_sns" {
  rule = aws_cloudwatch_event_rule.sfn_failed.name
  arn  = var.alerts_topic_arn
}
