variable "name" {
  type    = string
  default = null
}

variable "eks-version" {
  type    = string
  default = "1.32"
}

variable "owner" {
  type    = string
  default = "riley.snyder@harness.io"
}

variable "ami-type" {
  type    = string
  default = "AL2023_ARM_64_STANDARD"
}

variable "region" {
  type    = string
  default = "us-west-2"
}
