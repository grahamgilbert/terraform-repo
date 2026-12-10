resource "aws_cloudfront_distribution" "www_distribution" {


  origin {
    domain_name              = aws_s3_bucket.www.bucket_regional_domain_name
    origin_id                = var.root_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.site_content.id
  }

  enabled             = true
  default_root_object = "index.html"
  price_class         = "PriceClass_100"

  // All values are defaults from the AWS console.
  default_cache_behavior {

    viewer_protocol_policy = "redirect-to-https"
    compress               = true
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]

    // This needs to match the `origin_id` above.
    target_origin_id = var.root_domain_name
    min_ttl          = 0
    default_ttl      = 1800
    max_ttl          = 3600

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

  aliases = [var.root_domain_name]

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.cert.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }
}

resource "aws_cloudfront_origin_access_identity" "origin_access_identity" {
  comment = "Terraform managed"
}


