provider "aws" {
  region = "eu-west-2"

}


#fetch available AZs in the region
data "aws_availability_zones" "available" {
  state = "available"
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required", "opted-in"]
  }
}



module "vpc" {
  source = "terraform-aws-modules/vpc/aws"

  name                    = "my-vpc"
  cidr                    = "10.0.0.0/16"
  map_public_ip_on_launch = true
  enable_dns_hostnames    = true
  enable_dns_support      = true

  default_security_group_ingress = [
    {
      description = "Allow SSH from my IP"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      description = "Allow HTTP from anywhere"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
    cidr_blocks = "0.0.0.0/0" }
  ]
  default_security_group_egress = [
    {
      description = "Allow all outbound traffic"
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = "0.0.0.0/0"
    }
  ]

  azs             = data.aws_availability_zones.available.names
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]


  tags = {
    Terraform   = "true"
    Environment = "dev"
  }
}


# to get the free tier image of Amzaon 2023 linux X86_64
data "aws_ami" "testimage" {
  most_recent = true

  owners = ["137112412989"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
  }
  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
  filter {
    name   = "free-tier-eligible"
    values = ["true"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}


module "ec2-instance" {
  source                      = "terraform-aws-modules/ec2-instance/aws"
  version                     = "6.1.1"
  name                        = "my-ec2-instance"
  create_security_group       = false
  ami                         = data.aws_ami.testimage.id # Amazon Linux 2 AMI (HVM), SSD Volume Type
  instance_type               = "t2.micro"
  key_name                    = "london" # Replace with your key pair name
  vpc_security_group_ids      = [module.vpc.default_security_group_id]
  subnet_id                   = element(module.vpc.public_subnets, 0) # Place instance in the first public subnet
  associate_public_ip_address = true
  user_data                   = <<-EOF
                #!/bin/bash
                sudo yum update -y
                sudo yum install -y httpd
                sudo systemctl start httpd
                sudo systemctl enable httpd
                echo "<h1>Welcome to my web server</h1>" > /var/www/html/index.html
                EOF
  tags = {
    Name        = "MyWebServer"
    Environment = "dev"
    Terraform   = "true"
  }

  monitoring = false

  depends_on = [module.vpc]
}



