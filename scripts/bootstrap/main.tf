module "state_backend" {
  source = "git::https://github.com/example/terraform-aws-s3-backend.git?ref=v1.0.0"

  providers = {
    aws    = aws
    aws.dr = aws.dr
  }

  project     = "mtkp"
  environment = "platform"
  region      = var.region
  dr_region   = var.dr_region

  tags = {
    Purpose = "tf-state-backend"
  }
}
