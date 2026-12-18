variable "project_name" {
  type = string
}

variable "bucket_suffix" {
  description = "Globally unique suffix for the frontend bucket."
  type        = string
}

variable "image_tag_mutability" {
  type    = string
  default = "IMMUTABLE"
}
