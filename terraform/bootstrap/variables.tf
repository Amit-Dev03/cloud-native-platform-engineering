variable "aws_region" {
  description = "AWS region for Terraform bootstrap resources"
  type        = string
  default     = "ap-south-1"
}
variable "project_name" {
  description = "Project identifier used for AWS resource naming"
  type        = string
  default     = "cloud-native-platform"
}
