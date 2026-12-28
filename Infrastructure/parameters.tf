# Week 8: configuration lives in Parameter Store, not in the code.
# Only non-secret values. Passwords move to Secrets Manager in week 9.

locals {
  parameter_path = "/${var.project}"
  parameter_arn  = "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:parameter${local.parameter_path}"

  # Read by the EC2 instance; the last part of the name becomes the environment variable.
  app_parameters = {
    USE_S3_STORAGE = "true"
    S3_BUCKET_NAME = aws_s3_bucket.avatars.bucket
    S3_REGION      = var.region
  }

  # Read by the avatar check Lambda.
  lambda_parameters = {
    MAX_AVATAR_KB = tostring(var.max_avatar_kb)
    ALLOWED_TYPES = "png,jpeg,gif"
  }
}

resource "aws_ssm_parameter" "app" {
  for_each = local.app_parameters

  name  = "${local.parameter_path}/app/${each.key}"
  type  = "String"
  value = each.value
}

resource "aws_ssm_parameter" "lambda" {
  for_each = local.lambda_parameters

  name  = "${local.parameter_path}/lambda/${each.key}"
  type  = "String"
  value = each.value
}
