resource "aws_ecr_repository" "nginx_lb" {
  name                 = "nginx-lb"
  image_tag_mutability = "MUTABLE"
  force_delete         = true   # for easy destroy during testing

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name = "nginx-lb"
  }
}

resource "aws_ecr_repository" "backend" {
  name                 = "simple-backend"
  image_tag_mutability = "MUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name = "simple-backend"
  }
}