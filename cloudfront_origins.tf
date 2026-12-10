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

resource "aws_cloudfront_function" "site" {
  for_each = toset(["directory-request", "directory-response", "gilbertworks-redirect"])

  name    = "personal-sites-${each.key}"
  runtime = "cloudfront-js-2.0"
  publish = true
  code    = file("${path.module}/cloudfront_functions/${each.key}.js")
}
