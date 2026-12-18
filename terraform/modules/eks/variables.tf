variable "project_name" {
  type = string
}

variable "cluster_version" {
  type    = string
  default = "1.34"
}

variable "private_subnet_ids" {
  type = list(string)
}
