terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "egress-only-gateway-demo"
      Environment = var.environment
      ManagedBy   = "Terraform"
      BlogPost    = "VPC-EIGW-IPv6"
    }
  }
}
