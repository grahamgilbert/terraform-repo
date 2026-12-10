provider "aws" {
  alias  = "us_west_2"
  region = "us-west-2"
}

data "aws_canonical_user_id" "graham_at" {
  provider = aws.us_west_2
}

resource "aws_s3_bucket" "graham_at" {
  provider = aws.us_west_2
  bucket   = "grahamat"

  lifecycle {
    prevent_destroy = true
    # The dedicated resources manage ACLs, encryption, and website hosting.
    # The legacy provider does not initialise force_destroy in imported state.
    ignore_changes = [acl, force_destroy, grant, server_side_encryption_configuration, website]
  }
}

resource "aws_s3_bucket_website_configuration" "graham_at" {
  provider = aws.us_west_2
  bucket   = aws_s3_bucket.graham_at.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "graham_at" {
  provider = aws.us_west_2
  bucket   = aws_s3_bucket.graham_at.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

data "aws_iam_policy_document" "graham_at_origin" {
  # CloudFront uses the S3 website endpoint, which serves objects anonymously.
  statement {
    sid       = "AddPerm"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.graham_at.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }
  }

  statement {
    sid       = "AllowSignedCloudFrontRead"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.graham_at.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.graham_at.arn]
    }
  }

  # With ListBucket, S3 returns 404 for missing short links instead of 403.
  statement {
    sid       = "AllowSignedCloudFrontMissingObjectCheck"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.graham_at.arn]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.graham_at.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "graham_at" {
  provider = aws.us_west_2
  bucket   = aws_s3_bucket.graham_at.id
  policy   = data.aws_iam_policy_document.graham_at_origin.json
}

resource "aws_s3_bucket_acl" "graham_at" {
  provider = aws.us_west_2
  bucket   = aws_s3_bucket.graham_at.id

  access_control_policy {
    owner {
      id = data.aws_canonical_user_id.graham_at.id
    }

    grant {
      grantee {
        id   = data.aws_canonical_user_id.graham_at.id
        type = "CanonicalUser"
      }
      permission = "FULL_CONTROL"
    }

    dynamic "grant" {
      for_each = setproduct(["AllUsers", "AuthenticatedUsers"], ["READ", "READ_ACP"])
      content {
        grantee {
          type = "Group"
          uri  = "http://acs.amazonaws.com/groups/global/${grant.value[0]}"
        }
        permission = grant.value[1]
      }
    }
  }
}

locals {
  graham_at_domain    = "graham.at"
  graham_at_origin_id = "S3-grahamat"
  graham_at_validation = one([
    for option in aws_acm_certificate.graham_at.domain_validation_options : option
    if option.domain_name == local.graham_at_domain
  ])
}

resource "aws_acm_certificate" "graham_at" {
  domain_name       = local.graham_at_domain
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_cloudfront_distribution" "graham_at" {
  enabled         = true
  is_ipv6_enabled = true
  aliases         = [local.graham_at_domain]
  price_class     = "PriceClass_100"
  http_version    = "http2"

  origin {
    domain_name              = aws_s3_bucket.graham_at.bucket_regional_domain_name
    origin_id                = local.graham_at_origin_id
    origin_access_control_id = aws_cloudfront_origin_access_control.site_content.id
  }

  default_cache_behavior {
    viewer_protocol_policy = "redirect-to-https"
    target_origin_id       = local.graham_at_origin_id
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    min_ttl                = 0
    default_ttl            = 86400
    max_ttl                = 31536000

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.site["directory-request"].arn
    }

    function_association {
      event_type   = "viewer-response"
      function_arn = aws_cloudfront_function.site["directory-response"].arn
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate.graham_at.arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }
}

# The site only owns the apex alias and its certificate validation record.
data "aws_route53_zone" "graham_at" {
  name         = "${local.graham_at_domain}."
  private_zone = false
}

resource "aws_route53_record" "graham_at" {
  zone_id = data.aws_route53_zone.graham_at.zone_id
  name    = local.graham_at_domain
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.graham_at.domain_name
    zone_id                = aws_cloudfront_distribution.graham_at.hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "graham_at_certificate_validation" {
  zone_id = data.aws_route53_zone.graham_at.zone_id
  name    = local.graham_at_validation.resource_record_name
  type    = local.graham_at_validation.resource_record_type
  records = [local.graham_at_validation.resource_record_value]
  ttl     = 300
}

import {
  to = aws_s3_bucket.graham_at
  id = "grahamat"
}

import {
  to = aws_s3_bucket_website_configuration.graham_at
  id = "grahamat"
}

import {
  to = aws_s3_bucket_server_side_encryption_configuration.graham_at
  id = "grahamat"
}

import {
  to = aws_s3_bucket_policy.graham_at
  id = "grahamat"
}

import {
  to = aws_s3_bucket_acl.graham_at
  id = "grahamat"
}

import {
  to = aws_acm_certificate.graham_at
  id = "arn:aws:acm:us-east-1:236095642140:certificate/4b535db6-140e-41f9-b383-ba18ee3cfac4"
}

import {
  to = aws_cloudfront_distribution.graham_at
  id = "E3U978IDJUH7L0"
}

import {
  to = aws_route53_record.graham_at
  id = "Z1EZGTULZ8QYDO_graham.at_A"
}

import {
  to = aws_route53_record.graham_at_certificate_validation
  id = "Z1EZGTULZ8QYDO__923fcb45c08d1d584f2cb2e0ec631172.graham.at_CNAME"
}
