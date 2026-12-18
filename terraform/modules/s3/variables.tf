variable "bucket_name" {
  description = "Globally unique S3 bucket name for video storage"
  type        = string
}

variable "force_destroy" {
  description = "Allow Terraform destroy even if bucket contains objects (false recommended for prod)"
  type        = bool
  default     = false
}

variable "allowed_origins" {
  description = "Allowed CORS origins for S3 uploads/streaming"
  type        = list(string)
  default     = ["*"]
}
