terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    external = {
      source  = "hashicorp/external"
      version = "~> 2.3"
    }
  }
}

# Provided: your handle (your IAM user name, shortened). Everyone in this class shares one AWS account,
# so every resource is tagged with it and the checks only look at yours.
data "external" "me" {
  program = ["bash", "${path.module}/../.lab/handle.sh", "--json"]
}

provider "aws" {
  region = "us-east-1"
  default_tags {
    tags = {
      lab     = "terraform-import-harden"
      student = data.external.me.result.student
      Project = "clippy"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  # The old bucket. setup.sh created it with this name.
  bucket = "clippy-exports-${data.external.me.result.student}-${data.aws_caller_identity.current.account_id}"
}

# TODO 1 (Part 1): adopt the existing bucket with an `import` block and a matching
#                  resource "aws_s3_bucket" "exports". Run terraform plan: it must say
#                  "1 to import" and nothing to destroy.
#
# Example for Part 2 (remove the # at the start of each line when you reach Part 2, not before):
# resource "aws_s3_bucket_public_access_block" "exports" {
#   bucket                  = aws_s3_bucket.exports.id
#   block_public_acls       = true
#   block_public_policy     = true
#   ignore_public_acls      = true
#   restrict_public_buckets = true
# }

import {
  to = aws_s3_bucket.exports
  id = local.bucket
}

resource "aws_s3_bucket" "exports" {
  bucket = local.bucket
}



# TODO 2 (Part 2): make it safe, in code. One resource per setting (AWS provider v6):
#   - aws_s3_bucket_public_access_block   all four options true   (the example above: uncomment it)
#   - aws_s3_bucket_versioning            Enabled
#   - aws_s3_bucket_server_side_encryption_configuration   AES256
#   - aws_s3_bucket_lifecycle_configuration   expire objects under "exports/" after 30 days,
#                                             and also expire NONCURRENT versions after 30 days
#   - aws_s3_bucket_policy                deny every request that is not HTTPS (aws:SecureTransport = false)
#


resource "aws_s3_bucket_public_access_block" "exports" {
  bucket = aws_s3_bucket.exports.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "exports" {
  bucket = aws_s3_bucket.exports.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "exports" {
  bucket = aws_s3_bucket.exports.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "exports" {
  bucket     = aws_s3_bucket.exports.id
  depends_on = [aws_s3_bucket_versioning.exports]

  rule {
    id     = "expire-exports"
    status = "Enabled"
    filter {
      prefix = "exports/"
    }
    expiration {
      days = 30
    }
    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

resource "aws_s3_bucket_policy" "https_only" {
  bucket     = aws_s3_bucket.exports.id
  depends_on = [aws_s3_bucket_public_access_block.exports]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource  = [aws_s3_bucket.exports.arn, "${aws_s3_bucket.exports.arn}/*"]
      Condition = { Bool = { "aws:SecureTransport" = "false" } }
    }]
  })
}

output "bucket_name" {
  value = aws_s3_bucket.exports.bucket
}






# TODO 3 (Part 4): an output "bucket_name" with the name.
