resource "aws_db_subnet_group" "main" {
  name       = "db-subnet-group"
  description = "Subnet group for PostgreSQL RDS - private DB subnets across AZs"
  subnet_ids = module.vpc.database_subnet_ids

  tags = {
    Name = "db-subnet-group"
  }
}

resource "aws_db_instance" "postgres" {
  identifier             = "app-postgres"
  engine                 = "postgres"
  engine_version         = "16"
  instance_class         = "db.t4g.micro"
  allocated_storage      = 20
  storage_type           = "gp3"

  db_name                = "appdb"
  username               = "postgres"
  password               = var.db_password   # define in variables.tf
  port                   = 5432

  vpc_security_group_ids = [aws_security_group.rds.id]
  db_subnet_group_name   = aws_db_subnet_group.main.name

  multi_az               = true
  publicly_accessible    = false

  backup_retention_period = 7
  skip_final_snapshot     = true          # for testing; false in prod

  tags = {
    Name = "app-postgres"
  }
}