variable "aws_region" {
  type        = string
  description = "AWS region for the platform"
  default     = "ap-south-1"
}

variable "project_name" {
  type        = string
  description = "Short project identifier"
  default     = "cloud-native-platform"
}

variable "environment" {
  type        = string
  description = "Environment name"
  default     = "dev"
}

variable "vpc_cidr" {
  type        = string
  description = "VPC IPv4 CIDR"
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  type        = list(string)
  description = "Two availability zones for the VPC"
  default     = ["ap-south-1a", "ap-south-1b"]
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name"
  default     = "cnpe-dev-eks"
}

variable "kubernetes_version" {
  type        = string
  description = "EKS Kubernetes minor version"
  default     = "1.36"
}

variable "node_instance_types" {
  type        = list(string)
  description = "Managed node group EC2 instance types"
  default     = ["t3.large"]
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 4
}

variable "single_nat_gateway" {
  type        = bool
  description = "Use one NAT gateway to reduce lab cost; this is not multi-AZ HA"
  default     = true
}

variable "public_access_cidrs" {
  type        = list(string)
  description = "Trusted CIDRs allowed to access the EKS public API endpoint"
  default     = ["0.0.0.0/0"]
}
