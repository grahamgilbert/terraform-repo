resource "aws_cloudfront_origin_access_control" "site_content" {
  name                              = "personal-static-sites"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# The existing publish workflows send an object ACL with uploads.
resource "aws_s3_bucket_ownership_controls" "www" {
  bucket = aws_s3_bucket.www.id

  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

resource "aws_s3_bucket_ownership_controls" "graham_at" {
  provider = aws.us_west_2
  bucket   = aws_s3_bucket.graham_at.id

  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

# Ignore public ACLs while the site publish workflows still send public-read.
resource "aws_s3_bucket_public_access_block" "www" {
  bucket = aws_s3_bucket.www.id

  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "graham_at" {
  provider = aws.us_west_2
  bucket   = aws_s3_bucket.graham_at.id

  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true

  depends_on = [aws_s3_bucket_policy.graham_at]
}

resource "aws_cloudfront_function" "site" {
  for_each = toset(["directory-request", "directory-response", "gilbertworks-redirect"])

  name    = "personal-sites-${each.key}"
  runtime = "cloudfront-js-2.0"
  publish = true
  code    = file("${path.module}/cloudfront_functions/${each.key}.js")
}
