variable "project_name" {
  type = string
}

variable "frontend_bucket_name" {
  type = string
}

variable "frontend_bucket_regional_domain_name" {
  type = string
}

variable "frontend_bucket_arn" {
  type = string
}

variable "alb_domain_name" {
  description = "DNS name of the application load balancer."
  type        = string
}
