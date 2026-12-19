provider "aws" {
  region = var.aws_region
}

# Retrieve the default VPC dynamically
data "aws_vpc" "default" {
  default = true
}

# Create IAM Role for EC2 to assume
resource "aws_iam_role" "ec2_s3_access_role" {
  name               = "s3-role"
  assume_role_policy = file("${path.module}/assumerolepolicy.json")
}

# Create IAM Policy for S3 access
resource "aws_iam_policy" "s3_access_policy" {
  name        = "test-policy"
  description = "Policy granting S3 access to the EC2 instance role"
  policy      = file("${path.module}/policys3bucket.json")
}

# Attach the policy to the role
resource "aws_iam_role_policy_attachment" "test_attach" {
  role       = aws_iam_role.ec2_s3_access_role.name
  policy_arn = aws_iam_policy.s3_access_policy.arn
}

# Generate a random suffix for the S3 bucket name
resource "random_string" "bucket_suffix" {
  length  = 8
  upper   = false
  numeric = true
  special = false
}

# Create an S3 bucket with a unique name
resource "aws_s3_bucket" "test_bucket" {
  bucket = "test-bucket-for-ec2-access-${random_string.bucket_suffix.result}"
}

# Security group allowing SSH access
resource "aws_security_group" "ec2_security_group" {
  name        = "ec2-security-group"
  description = "Allow SSH inbound traffic and all outbound traffic"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Generate an SSH key pair and save the private key locally (gitignored)
resource "tls_private_key" "ssh_key" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "aws_key_pair" "key_pair" {
  key_name   = "ec2-key"
  public_key = tls_private_key.ssh_key.public_key_openssh
}

resource "local_file" "private_key" {
  content         = tls_private_key.ssh_key.private_key_pem
  filename        = "${path.module}/ec2-key.pem"
  file_permission = "0400"
}

# IAM instance profile linking the role to the EC2 instance
resource "aws_iam_instance_profile" "ec2_instance_profile" {
  name = "ec2-instance-profile"
  role = aws_iam_role.ec2_s3_access_role.name
}

# Launch EC2 instance with the IAM instance profile
resource "aws_instance" "ec2_instance" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.key_pair.key_name
  vpc_security_group_ids      = [aws_security_group.ec2_security_group.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2_instance_profile.name
  associate_public_ip_address = true

  tags = {
    Name = "EC2-Test-Instance"
  }
}
