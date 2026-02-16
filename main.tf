resource "aws_vpc" "vpc"{

    cidr_block = "10.0.1.0/24"

    tags = {
        name = "AWS VPC"
    }

}


resource "aws_security_group" "aws-sg"{
    name = "AWS Security Group"
    vpc_id = aws_vpc.vpc.id

    ingress  {
        from_port= 80
        to_port= 80
        protocol= "tcp"
        description= "HTTP ingress"
        cidr_blocks = ["0.0.0.0/0"]
    }

    ingress {
        from_port= 22
        to_port= 22
        protocol= "tcp"
        description= "SSH ingress"
        cidr_blocks = ["0.0.0.0/0"]
    }

    egress{
        from_port = 0
        to_port = 0
        protocol = "-1"
        description = "SSH Egress"
        cidr_blocks = ["0.0.0.0/0"]
    }

} 


resource "aws_subnet" "default"{
    vpc_id = aws_vpc.vpc.id
    cidr_block = "10.0.1.16/28"
    availability_zone = "${var.region}a"
    tags = {
        name = "AWS subnet"
    }

}

data "aws_ami" "ami"{
    owners = ["amazon"]
    most_recent = true
    filter {
        name   = "name"
        values = ["al2023-ami-*-x86_64"]
    }
  } 

resource "aws_route_table" "rt"{

    vpc_id = aws_vpc.vpc.id
    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.aws-igw.id
    }
    
}

resource "aws_internet_gateway" "aws-igw"{

    vpc_id = aws_vpc.vpc.id

}

resource "aws_route_table_association" "a" {
  subnet_id      = aws_subnet.default.id
  route_table_id = aws_route_table.rt.id
}

resource "aws_key_pair" "key"{

    key_name = "generated key"
    public_key = tls_private_key.rsa.public_key_openssh
}

resource "tls_private_key" "rsa" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "local_file" "ssh_key" {
  filename = "${path.module}/my-key.pem"
  content  = tls_private_key.rsa.private_key_pem
  file_permission = "0400"
}

resource "aws_instance" "aws-ec2"{
    associate_public_ip_address = true
    instance_type = var.instance-type
    ami = data.aws_ami.ami.id
    vpc_security_group_ids = [aws_security_group.aws-sg.id]
    subnet_id = aws_subnet.default.id
    key_name      = aws_key_pair.key.key_name

}