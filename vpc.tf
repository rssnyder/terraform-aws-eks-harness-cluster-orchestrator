data "aws_vpc" "ise-lab" {
  tags = {
    Name = "ise-lab"
  }
}

data "aws_security_group" "ise-lab-default" {
  vpc_id = data.aws_vpc.ise-lab.id

  filter {
    name   = "description"
    values = ["default VPC security group"]
  }
}

data "aws_subnets" "ise-lab-private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.ise-lab.id]
  }

  tags = {
    type = "private"
  }
}

data "aws_subnets" "ise-lab-public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.ise-lab.id]
  }

  tags = {
    type = "public"
  }
}
