# resource "aws_route53_zone" "main" {
#   name = "grahamgilbert.com"
# }

terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}
