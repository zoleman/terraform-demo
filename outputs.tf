output "rds_endpoint" {
  description = "The connection endpoint for the PostgreSQL RDS instance"
  value       = aws_db_instance.postgres.endpoint
}

output "rds_db_name" {
  value = aws_db_instance.postgres.db_name
}

output "rds_username" {
  value = aws_db_instance.postgres.username
}

output "rds_security_group_id" {
  value = aws_security_group.rds.id
}

output "rds_connection_url_template" {
  description = "DATABASE_URL template – replace <password> with real value"
  sensitive   = true
  value       = "postgres://${aws_db_instance.postgres.username}:<password>@${aws_db_instance.postgres.endpoint}/${aws_db_instance.postgres.db_name}?sslmode=require"
}

output "ecr_nginx_lb_uri" {
  value = aws_ecr_repository.nginx_lb.repository_url
}

output "ecr_backend_uri" {
  value = aws_ecr_repository.backend.repository_url
}

# outputs.tf
#output "backend_private_ips" {
#  value = aws_instance.backend[*].private_ip
#}