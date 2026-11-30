variable "name" { type = string }
variable "vpc_cidr" { type = string }

variable "availability_zones" {
  type = list(string)
  validation {
    condition     = length(var.availability_zones) == 2
    error_message = "This lab module expects exactly two availability zones."
  }
}

variable "public_subnet_cidrs" {
  type = list(string)
  validation {
    condition     = length(var.public_subnet_cidrs) == 2
    error_message = "Provide exactly two public subnet CIDRs."
  }
}

variable "private_subnet_cidrs" {
  type = list(string)
  validation {
    condition     = length(var.private_subnet_cidrs) == 2
    error_message = "Provide exactly two private subnet CIDRs."
  }
}

variable "single_nat_gateway" {
  type        = bool
  default     = true
  description = "One NAT is cheaper but creates a single-AZ egress dependency."
}
