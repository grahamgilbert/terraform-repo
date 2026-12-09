locals {
  encrypted_buckets = {
    www                       = aws_s3_bucket.www.id
    three_oh_one              = aws_s3_bucket.three_oh_one.id
    log_bucket                = aws_s3_bucket.log_bucket.id
    gilbertworks              = aws_s3_bucket.gilbertworks.id
    gilbertworks_www_redirect = aws_s3_bucket.gilbertworks_www_redirect.id
  }

  bucket_acls = {
    www          = "private"
    three_oh_one = "public-read"
    log_bucket   = "log-delivery-write"
    gilbertworks = "private"
  }
}

resource "aws_s3_bucket_acl" "site" {
  for_each = local.bucket_acls

  bucket = local.encrypted_buckets[each.key]
  acl    = each.value
}

resource "aws_s3_bucket_server_side_encryption_configuration" "site" {
  for_each = local.encrypted_buckets

  bucket = each.value

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_website_configuration" "www" {
  bucket = aws_s3_bucket.www.id

  index_document {
    suffix = "index.html"
  }
}

resource "aws_s3_bucket_website_configuration" "three_oh_one" {
  bucket = aws_s3_bucket.three_oh_one.id

  redirect_all_requests_to {
    host_name = var.root_domain_name
    protocol  = "https"
  }
}

resource "aws_s3_bucket_website_configuration" "gilbertworks_www_redirect" {
  bucket = aws_s3_bucket.gilbertworks_www_redirect.id

  redirect_all_requests_to {
    host_name = local.gilbertworks_domain_name
    protocol  = "https"
  }
}

resource "aws_s3_bucket_logging" "www" {
  bucket        = aws_s3_bucket.www.id
  target_bucket = aws_s3_bucket.log_bucket.id
  target_prefix = "logs/"

  depends_on = [aws_s3_bucket_acl.site["log_bucket"]]
}

resource "aws_s3_bucket_lifecycle_configuration" "log_bucket" {
  bucket = aws_s3_bucket.log_bucket.id

  rule {
    id     = "tf-s3-lifecycle-20201230060931441500000003"
    status = "Enabled"

    filter {}

    expiration {
      days = 120
    }
  }
}

import {
  for_each = local.bucket_acls
  to       = aws_s3_bucket_acl.site[each.key]
  id       = "${local.encrypted_buckets[each.key]},${each.value}"
}

import {
  for_each = local.encrypted_buckets
  to       = aws_s3_bucket_server_side_encryption_configuration.site[each.key]
  id       = each.value
}

import {
  to = aws_s3_bucket_website_configuration.www
  id = aws_s3_bucket.www.id
}

import {
  to = aws_s3_bucket_website_configuration.three_oh_one
  id = aws_s3_bucket.three_oh_one.id
}

import {
  to = aws_s3_bucket_website_configuration.gilbertworks_www_redirect
  id = aws_s3_bucket.gilbertworks_www_redirect.id
}

import {
  to = aws_s3_bucket_logging.www
  id = aws_s3_bucket.www.id
}

import {
  to = aws_s3_bucket_lifecycle_configuration.log_bucket
  id = aws_s3_bucket.log_bucket.id
}
