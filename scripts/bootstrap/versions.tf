terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source                = "hashicorp/aws"
      version               = "~> 5.0"
      configuration_aliases = [aws.dr]
    }
  }

  # Phase 1 (initial bootstrap): use the commented local backend below.
  # Phase 2 (after the bucket exists): switch to s3 with -migrate-state.
  #
  # backend "local" {}
  # backend "s3"    {}
}

provider "aws" {
  region = var.region
}

provider "aws" {
  alias  = "dr"
  region = coalesce(var.dr_region, var.region)
}
