variable "region" {
  description = "AWS region for all resources"
  type        = string
  default     = "eu-central-1"
}

variable "project" {
  description = "Prefix for all resource names (lowercase letters, digits, hyphens)"
  type        = string
  default     = "jens-grocery"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,20}$", var.project))
    error_message = "Use 3-21 characters: lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Deployment environment, used as a tag"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Use dev, staging or prod."
  }
}

variable "owner" {
  description = "Person responsible for the resources, used as a tag"
  type        = string
  default     = "jens"
}

variable "vpc_cidr" {
  description = "Address range of the VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "my_ip_cidr" {
  description = "Your own public IP with /32, the only address allowed to use SSH"
  type        = string

  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0)) && endswith(var.my_ip_cidr, "/32")
    error_message = "Enter a single IPv4 address with /32, for example 203.0.113.10/32."
  }
}

variable "public_key_path" {
  description = "Path to the public SSH key that is installed on the EC2 instance"
  type        = string
  default     = "~/.ssh/grocery_key.pub"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "repo_url" {
  description = "Public Git repository with the application"
  type        = string
  default     = "https://github.com/Appeyron/AWS_grocery.git"
}

variable "repo_branch" {
  description = "Branch to deploy"
  type        = string
  default     = "version2"
}

variable "max_avatar_kb" {
  description = "Largest avatar the Lambda function accepts, in KB"
  type        = number
  default     = 1024
}
