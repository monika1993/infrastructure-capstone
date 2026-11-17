terraform {
  backend "s3" {
    bucket         = "tfstate-monika1993-639267898581"
    key            = "infrastructure-capstone/terraform.tfstate"
    region         = "eu-west-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}