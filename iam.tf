resource "aws_iam_role" "ec2_ecr_role" {
  name = "ec2-ecr-pull-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ecr_pull" {
  role       = aws_iam_role.ec2_ecr_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name_prefix = "ec2-ecr-profile-"
  role = aws_iam_role.ec2_ecr_role.name
}

#resource "aws_instance" "backend" {
#
#  ami           = data.aws_ami.amazon_linux.id
#  instance_type = "t3.micro"
#
#  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name
#
#}