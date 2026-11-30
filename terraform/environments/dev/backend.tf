terraform {
  backend "s3" {
    bucket       = "my-web-app-terraform-state-987322498844"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
