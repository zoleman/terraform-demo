provider "aws" {
  region = "eu-central-1"
}

module "vpc" {
  source = "./modules/vpc"

  vpc_name = "zoltan-vpc"
  vpc_cidr = "10.0.0.0/16"
  availability_zones = ["eu-central-1a", "eu-central-1b", "eu-central-1c"]
}

# ───────────────────────────────────────────────
# Examples how to use VPC module outputs
# ───────────────────────────────────────────────

# Just show the VPC ID (very common)
output "my_vpc_id" {
  description = "VPC ID created by the module"
  value       = module.vpc.vpc_id
}

# Show all public subnet IDs
output "public_subnets" {
  description = "List of public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

# Show all private subnet IDs
output "private_subnets" {
  description = "List of private subnet IDs – these are where your EC2 servers will go"
  value       = module.vpc.private_subnet_ids
}

# Example: map private subnets by AZ (useful when launching one EC2 per AZ)
output "private_subnets_by_az" {
  description = "Private subnets mapped by availability zone"
  value       = module.vpc.private_subnet_ids_by_az
}