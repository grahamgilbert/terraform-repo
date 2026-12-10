resource "aws_s3_bucket" "www" {
  bucket        = var.bucket_name
  force_destroy = true

  lifecycle {
    ignore_changes = [acl, grant, logging, server_side_encryption_configuration, website]
  }
}

data "aws_iam_policy_document" "s3_policy" {
  statement {
    sid       = "AllowSignedCloudFrontRead"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.www.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.www_distribution.arn]
    }
  }

  statement {
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.www.arn}/*"]

    principals {
      type        = "AWS"
      identifiers = [aws_cloudfront_origin_access_identity.origin_access_identity.iam_arn]
    }
  }

  statement {
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.www.arn]

    principals {
      type        = "AWS"
      identifiers = [aws_cloudfront_origin_access_identity.origin_access_identity.iam_arn]
    }
  }
}

resource "aws_s3_bucket_policy" "www" {
  bucket = aws_s3_bucket.www.id
  policy = data.aws_iam_policy_document.s3_policy.json
}

resource "aws_s3_bucket" "three_oh_one" {
  bucket        = var.three_oh_one_name
  force_destroy = true

  lifecycle {
    ignore_changes = [acl, grant, server_side_encryption_configuration, website]
  }
}

resource "aws_s3_bucket_policy" "three_oh_one" {
  bucket = aws_s3_bucket.three_oh_one.id

  policy = <<POLICY
{
  "Version": "2012-10-17",
  "Id": "grahamsfancy301policy",
  "Statement": [
    {
      "Sid": "AddPerm",
      "Effect": "Allow",
      "Principal": "*",
      "Action": "s3:GetObject",
      "Resource":["arn:aws:s3:::${var.three_oh_one_name}/*"]
    }
  ]
}
POLICY
}

resource "aws_s3_bucket" "log_bucket" {
  bucket        = "grahamgilbert-logs"
  force_destroy = true

  lifecycle {
    ignore_changes = [acl, grant, lifecycle_rule, server_side_encryption_configuration]
  }
}

data "aws_iam_policy_document" "ggcom_policydoc" {
  statement {
    actions = ["s3:*"]
    resources = [
      "${aws_s3_bucket.www.arn}/*",
      aws_s3_bucket.www.arn,
    ]
    effect = "Allow"
  }

  statement {
    actions = ["cloudfront:CreateInvalidation"]
    resources = [
      aws_cloudfront_distribution.www_distribution.arn,
    ]
    effect = "Allow"
  }
}

resource "aws_iam_user" "www_deploy_user" {
  name = "www_deploy_user"
}

resource "aws_iam_user_policy" "www_deploy_user_policy" {
  name   = aws_iam_user.www_deploy_user.name
  user   = aws_iam_user.www_deploy_user.name
  policy = join("", data.aws_iam_policy_document.ggcom_policydoc.*.json)
}
