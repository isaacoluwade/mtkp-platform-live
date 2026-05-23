terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source                = "hashicorp/aws"
      version               = "~> 5.0"
      configuration_aliases = [aws.dr, aws.us_east_1]
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Environment = var.environment
      Project     = var.project
      ManagedBy   = "terraform"
      Repo        = "mtkp-platform-live"
    }
  }
}

# prod-dr is itself the DR target. Alias points at primary region so the
# configuration_aliases requirement is satisfied without provisioning extra resources.
provider "aws" {
  alias  = "dr"
  region = var.region
}

# us-east-1 alias for ACM certificates used by CloudFront.
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}
