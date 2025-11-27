terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = var.region
}

resource "random_id" "rid" {
  byte_length = 4
}

resource "tls_private_key" "ansible_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "local_file" "private_key" {
  content         = tls_private_key.ansible_key.private_key_pem
  filename        = "${path.module}/id_ansible"
  file_permission = "0600"
}

resource "aws_key_pair" "ansible" {
  key_name   = "ansible-key-${random_id.rid.hex}"
  public_key = tls_private_key.ansible_key.public_key_openssh
}

resource "aws_security_group" "sg" {
  name        = "ansible-sg-${random_id.rid.hex}"
  description = "allow ssh and http"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "web" {
  ami                         = var.ami
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.ansible.key_name
  associate_public_ip_address = true
  security_groups             = [aws_security_group.sg.name]

  tags = {
    Name = "ansible-web"
  }
}

resource "local_file" "inventory" {
  content  = templatefile("${path.module}/hosts.tmpl", {
    host_ip = aws_instance.web.public_ip,
    user    = "ubuntu",
    keyfile = "${path.module}/id_ansible"
  })
  filename = "${path.module}/hosts.ini"
}

resource "null_resource" "run_ansible" {
  depends_on = [aws_instance.web, local_file.inventory]

  provisioner "local-exec" {
    command     = "ANSIBLE_HOST_KEY_CHECKING=False ansible-playbook -i ${local_file.inventory.filename} ${path.module}/install-nginx.yml"
    interpreter = ["/bin/bash", "-c"]
  }
}
