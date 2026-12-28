# Week 7: the EC2 instance gets a role instead of access keys

data "aws_iam_policy_document" "ec2_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  name               = "${var.project}-app-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_trust.json
}

data "aws_iam_policy_document" "app" {
  statement {
    sid       = "ReadAndWriteAvatars"
    actions   = ["s3:GetObject", "s3:PutObject"]
    resources = ["${aws_s3_bucket.avatars.arn}/avatars/*"]
  }

  statement {
    sid     = "ReadAppConfig"
    actions = ["ssm:GetParametersByPath"]
    resources = [
      "${local.parameter_arn}/app",
      "${local.parameter_arn}/app/*",
    ]
  }
}

resource "aws_iam_role_policy" "app" {
  name   = "app-permissions"
  role   = aws_iam_role.app.id
  policy = data.aws_iam_policy_document.app.json
}

resource "aws_iam_instance_profile" "app" {
  name = "${var.project}-app-profile"
  role = aws_iam_role.app.name
}
