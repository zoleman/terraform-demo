resource "aws_security_group" "rds" {
  name        = "rds-postgresql"
  description = "Security group for RDS PostgreSQL - only app tier allowed"
  vpc_id      = module.vpc.vpc_id

  tags = {
    Name = "rds-postgresql"
  }
}

# Inbound: PostgreSQL port ONLY from app/private subnets
resource "aws_security_group_rule" "rds_ingress_postgres_from_app" {
  type              = "ingress"
  from_port         = 5432
  to_port           = 5432
  protocol          = "tcp"
  cidr_blocks       = module.vpc.private_subnet_cidrs

  security_group_id = aws_security_group.rds.id
}

# Explicitly deny all other outbound (good hygiene – although default is deny)
resource "aws_security_group_rule" "rds_egress_deny_all" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]

  security_group_id = aws_security_group.rds.id
}


resource "aws_security_group" "app_servers" {
  name        = "app-servers"
  description = "Security group for application EC2 instances"
  vpc_id      = module.vpc.vpc_id

  tags = {
    Name = "app-servers"
  }
}

# Allow outbound to RDS PostgreSQL (from app to DB)
resource "aws_security_group_rule" "app_egress_to_rds" {
  type                     = "egress"
  from_port                = 5432
  to_port                  = 5432
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.rds.id

  security_group_id = aws_security_group.app_servers.id
}

# Allow all outbound internet (EC2 needs to pull docker images, packages, etc.)
resource "aws_security_group_rule" "app_egress_internet" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]

  security_group_id = aws_security_group.app_servers.id
}

# ----------------------------------------
# Security group for LB EC2
# ----------------------------------------
resource "aws_security_group" "nginx_lb" {
  name        = "nginx-lb"
  description = "Allow 8080 from anywhere and outbound to backend"
  vpc_id      = module.vpc.vpc_id

  # SSH from your IP
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["85.67.182.21/32"]
  }

  # Inbound from anywhere
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Outbound to backend SG
  egress {
    from_port                = 8080
    to_port                  = 8080
    protocol                 = "tcp"
    security_groups          = [aws_security_group.app_servers.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "nginx-lb"
  }
}

# Inbound 8080 from anywhere
#resource "aws_security_group_rule" "lb_inbound_8080" {
#  type        = "ingress"
#  from_port   = 8080
#  to_port     = 8080
#  protocol    = "tcp"
#  cidr_blocks = ["0.0.0.0/0"]
#
#  security_group_id = aws_security_group.nginx_lb.id
#}

# Outbound to backend SG (will be created below)
#resource "aws_security_group_rule" "lb_egress_to_backend" {
#  type                     = "egress"
#  from_port                = 8080
#  to_port                  = 8080
#  protocol                 = "tcp"
#  destination_security_group_id = aws_security_group.app_servers.id
#
#  security_group_id = aws_security_group.nginx_lb.id
#}

# ----------------------------------------
# Loop over public subnets to create LB EC2s
# ----------------------------------------
resource "aws_instance" "nginx_lb_instances" {
  count         = length(module.vpc.public_subnet_ids)
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"
  subnet_id     = module.vpc.public_subnet_ids[count.index]
  key_name = "zoltan-key-lb-ec2-key"
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name
  vpc_security_group_ids = [aws_security_group.nginx_lb.id]

  user_data = <<-EOF
#!/bin/bash
set -xe

# Log everything to a file for debugging
exec > >(tee /var/log/user-data.log|logger -t user-data -s 2>/dev/console) 2>&1

# Update system
yum update -y

# Install unzip
yum install -y unzip

# Install AWS CLI v2
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "/tmp/awscliv2.zip"
unzip /tmp/awscliv2.zip -d /tmp
/tmp/aws/install

# Install Docker
amazon-linux-extras disable docker
amazon-linux-extras enable docker=latest
yum install -y docker
systemctl enable docker
systemctl start docker

# Add ec2-user to docker group
usermod -aG docker ec2-user

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Authenticate to ECR
aws ecr get-login-password --region eu-central-1 | docker login --username AWS --password-stdin 554422868760.dkr.ecr.eu-central-1.amazonaws.com

# Pull backend image
docker pull 554422868760.dkr.ecr.eu-central-1.amazonaws.com/nginx-lb:v1.0

# Copy docker-compose.yml from S3
aws s3 cp s3://zoltan-devops-docker/docker-compose.yml /home/ec2-user/docker-compose.yml
chown ec2-user:ec2-user /home/ec2-user/docker-compose.yml

# Start containers as ec2-user
sudo -u ec2-user docker-compose -f /home/ec2-user/docker-compose.yml up -d
EOF

  tags = {
    Name = "nginx-lb-${count.index + 1}"
  }
}

# ----------------------------------------
# Loop over private subnets to create backend EC2s
# ----------------------------------------
resource "aws_instance" "backend_instances" {
  count         = length(module.vpc.private_subnet_ids)
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"
  subnet_id     = module.vpc.private_subnet_ids[count.index]
  key_name = "zoltan-key-lb-ec2-key"
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name
  vpc_security_group_ids = [aws_security_group.app_servers.id]

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              amazon-linux-extras enable docker
              yum install -y docker
              systemctl enable docker
              systemctl start docker

              curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
              chmod +x /usr/local/bin/docker-compose

              aws ecr get-login-password --region eu-central-1 | docker login --username AWS --password-stdin 554422868760.dkr.ecr.eu-central-1.amazonaws.com

              # Pull backend image
              docker pull 554422868760.dkr.ecr.eu-central-1.amazonaws.com/simple-backend:latest

              # Run one container per backend EC2
              docker run -d --name backend -p 8080:8080 554422868760.dkr.ecr.eu-central-1.amazonaws.com/simple-backend:v1.0
              EOF

  tags = {
    Name = "backend-${count.index + 1}"
  }
}

# ----------------------------------------
# Backend SG: allow inbound from LB SG
# ----------------------------------------
resource "aws_security_group_rule" "backend_ingress_from_lb" {
  type                     = "ingress"
  from_port                = 8080
  to_port                  = 8080
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.nginx_lb.id
  security_group_id        = aws_security_group.app_servers.id
}


