# ----------------------------------------
# ALB Security Group
# ----------------------------------------
resource "aws_security_group" "alb_sg" {
  name        = "alb-sg"
  description = "Allow HTTP inbound and outbound to nginx LB EC2s"
  vpc_id      = module.vpc.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port                = 0
    to_port                  = 0
    protocol                 = "-1"
    security_groups          = [aws_security_group.nginx_lb.id]
  }

  tags = {
    Name = "alb-sg"
  }
}

# ----------------------------------------
# Application Load Balancer
# ----------------------------------------
resource "aws_lb" "internet_alb" {
  name               = "internet-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = module.vpc.public_subnet_ids

  tags = {
    Name = "internet-alb"
  }
}

# ----------------------------------------
# Target Group pointing to nginx EC2s
# ----------------------------------------
resource "aws_lb_target_group" "nginx_tg" {
  name     = "nginx-tg"
  port     = 8080                   # nginx host port
  protocol = "HTTP"
  vpc_id   = module.vpc.vpc_id

  health_check {
    path                = "/"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = "200-399"
  }

  tags = {
    Name = "nginx-tg"
  }
}

# ----------------------------------------
# Register the nginx EC2s as targets
# ----------------------------------------
resource "aws_lb_target_group_attachment" "nginx_targets" {
  count            = length(aws_instance.nginx_lb_instances)
  target_group_arn = aws_lb_target_group.nginx_tg.arn
  target_id        = aws_instance.nginx_lb_instances[count.index].id
  port             = 8080
}

# ----------------------------------------
# ALB Listener on port 80
# ----------------------------------------
resource "aws_lb_listener" "http_listener" {
  load_balancer_arn = aws_lb.internet_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.nginx_tg.arn
  }
}