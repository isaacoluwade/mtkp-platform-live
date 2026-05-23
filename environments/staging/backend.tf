terraform {
  backend "s3" {
    bucket         = "mtkp-platform-use1-state"
    key            = "envs/staging/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "mtkp-platform-use1-state-locks"
    kms_key_id     = "alias/mtkp-platform-use1-state"
    encrypt        = true
  }
}
