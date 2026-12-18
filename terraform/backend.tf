# Remote state backend (S3 + DynamoDB locking) for production teams.
# Uncomment after creating your state S3 bucket and DynamoDB lock table:
#
# terraform {
#   backend "s3" {
#     bucket         = "your-terraform-state-bucket"
#     key            = "netflix-clone/prod/terraform.tfstate"
#     region         = "ap-southeast-2"
#     dynamodb_table = "terraform-state-locks"
#     encrypt        = true
#   }
# }
