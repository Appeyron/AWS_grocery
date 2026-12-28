# Week 8: checks every uploaded avatar and removes files that are no real images

data "archive_file" "avatar_check" {
  type        = "zip"
  source_file = "${path.module}/lambda/avatar_check.py"
  output_path = "${path.module}/.build/avatar_check.zip"
}

data "aws_iam_policy_document" "lambda_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "avatar_check" {
  name               = "${var.project}-avatar-check-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_trust.json
}

data "aws_iam_policy_document" "avatar_check" {
  statement {
    sid       = "CheckAndDeleteAvatars"
    actions   = ["s3:GetObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.avatars.arn}/avatars/*"]
  }

  statement {
    sid     = "ReadLambdaConfig"
    actions = ["ssm:GetParametersByPath"]
    resources = [
      "${local.parameter_arn}/lambda",
      "${local.parameter_arn}/lambda/*",
    ]
  }

  statement {
    sid       = "WriteOwnLogs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.avatar_check.arn}:*"]
  }
}

resource "aws_iam_role_policy" "avatar_check" {
  name   = "avatars-config-logs"
  role   = aws_iam_role.avatar_check.id
  policy = data.aws_iam_policy_document.avatar_check.json
}

resource "aws_cloudwatch_log_group" "avatar_check" {
  name              = "/aws/lambda/${var.project}-avatar-check"
  retention_in_days = 7
}

resource "aws_lambda_function" "avatar_check" {
  function_name    = "${var.project}-avatar-check"
  description      = "Deletes uploaded avatars that are too large or no real images"
  role             = aws_iam_role.avatar_check.arn
  runtime          = "python3.13"
  handler          = "avatar_check.handler"
  filename         = data.archive_file.avatar_check.output_path
  source_code_hash = data.archive_file.avatar_check.output_base64sha256
  timeout          = 15

  environment {
    variables = {
      PARAMETER_PATH = "${local.parameter_path}/lambda"
    }
  }

  depends_on = [
    aws_iam_role_policy.avatar_check,
    aws_cloudwatch_log_group.avatar_check,
  ]
}

# S3 is allowed to start the function, but only from this bucket.
resource "aws_lambda_permission" "s3" {
  statement_id   = "AllowAvatarBucket"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.avatar_check.function_name
  principal      = "s3.amazonaws.com"
  source_arn     = aws_s3_bucket.avatars.arn
  source_account = data.aws_caller_identity.current.account_id
}

resource "aws_s3_bucket_notification" "avatars" {
  bucket = aws_s3_bucket.avatars.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.avatar_check.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "avatars/"
  }

  depends_on = [aws_lambda_permission.s3]
}
