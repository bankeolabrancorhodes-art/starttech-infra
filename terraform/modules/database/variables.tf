variable "project_name" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "eks_security_group_id" {
  description = "EKS cluster security group permitted to access Redis."
  type        = string
}
