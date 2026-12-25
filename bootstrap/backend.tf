terraform {
  backend "s3" {
    bucket       = "tfstate-555751474470-eu-north-1"
    key          = "bootstrap/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}
