output "vpc_id" {
  description = "The ID of the created VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "List of IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "List of IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "database_subnet_ids" {
  description = "List of IDs of the db subnets"
  value       = aws_subnet.database[*].id
}

output "private_subnet_ids_by_az" {
  description = "Map of private subnet IDs by availability zone"
  value = {
    for idx, subnet in aws_subnet.private :
    subnet.availability_zone => subnet.id
  }
}

output "igw_id" {
  description = "The ID of the Internet Gateway"
  value       = aws_internet_gateway.public-igw.id
}

output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs (one per AZ)"
  value       = aws_nat_gateway.nat-gateway[*].id
}

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "List of private route table IDs (one per AZ)"
  value       = aws_route_table.private[*].id
}

output "private_subnet_cidrs" {
  description = "Calculated CIDR blocks of the private/app subnets"
  value       = [for subnet in aws_subnet.private : subnet.cidr_block]
}

output "database_subnet_cidrs" {
  description = "Calculated CIDR blocks of the database subnets"
  value       = [for subnet in aws_subnet.database : subnet.cidr_block]
}

