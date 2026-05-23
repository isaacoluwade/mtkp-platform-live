terraform {
  backend "s3" {
    # prod-dr's state lives in the DR replica of the state bucket
    # (created cross-region by the primary's terraform-aws-s3-backend module).
    bucket         = "mtkp-platform-use1-state-replica"
    key            = "envs/prod-dr/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "mtkp-platform-use1-state-locks"
    kms_key_id     = "alias/mtkp-platform-use1-state"
    encrypt        = true
  }
}
