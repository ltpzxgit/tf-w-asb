variable "region" {
  default = "ap-southeast-1"
}

variable "ami" {
  # TODO: Replace this with a valid Ubuntu 22.04 AMI for your AWS account & region.
  default = "ami-0827b3068f1548bf6"
}

variable "instance_type" {
  default = "t3.micro"
}
