# Week 7: private bucket for user avatars

data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "avatars" {
  # Bucket names are unique worldwide, so the account ID is added.
  bucket = "${var.project}-avatars-${data.aws_caller_identity.current.account_id}"

  # Learning project: "terraform destroy" may delete a bucket that still holds files.
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "avatars" {
  bucket = aws_s3_bucket.avatars.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "avatars" {
  bucket = aws_s3_bucket.avatars.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "avatars" {
  bucket = aws_s3_bucket.avatars.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "avatars" {
  bucket = aws_s3_bucket.avatars.id

  rule {
    id     = "delete-old-versions"
    status = "Enabled"

    filter {
      prefix = "avatars/"
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }

  depends_on = [aws_s3_bucket_versioning.avatars]
}
