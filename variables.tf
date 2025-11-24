variable "name" {
  description = "Project name prefix for resource naming"
  type        = string
}

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}

variable "allowed_ssh_ip" {
  description = "IP allowed to SSH into EC2 instances"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for bastion and web servers"
  type        = string
}

variable "db_instance_type" {
  description = "EC2 instance type for database server"
  type        = string
}

variable "key_name" {
  description = "Name of the SSH key pair"
  type        = string
}
