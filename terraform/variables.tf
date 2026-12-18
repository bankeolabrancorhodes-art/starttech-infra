variable "aws_region" {
  type    = string
  default = "eu-west-1"
}

variable "project_name" {
  type    = string
  default = "starttech"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "availability_zones" {
  type    = list(string)
  default = ["eu-west-1a", "eu-west-1b"]
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "enable_nat_gateway" {
  type        = bool
  default     = false
  description = "NAT Gateway is billable. Keep disabled until deployment is approved."
}

variable "eks_cluster_version" {
  type    = string
  default = "1.34"
}

variable "bucket_suffix" {
  type        = string
  default     = "change-me-001"
  description = "Unique suffix for the globally unique frontend bucket."
}
