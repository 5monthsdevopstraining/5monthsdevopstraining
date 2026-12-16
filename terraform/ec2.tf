# ---------------- Private App EC2 ----------------
resource "aws_instance" "private_app" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private.id
  vpc_security_group_ids      = [aws_security_group.private_app.id]
  key_name                    = aws_key_pair.main.key_name
  associate_public_ip_address = false
  user_data                   = file("${path.module}/scripts/private-app-userdata.sh")

  root_block_device {
    volume_size           = 8
    volume_type           = "gp3"
    delete_on_termination = true
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "ec2-pvt-app-${local.name_suffix}-01"
  }
}

# ---------------- Public App EC2 ----------------
resource "aws_instance" "public_app" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.public_app.id]
  key_name               = aws_key_pair.main.key_name

  user_data = templatefile("${path.module}/scripts/public-app-userdata.sh.tpl", {
    private_app_ip = aws_instance.private_app.private_ip
  })

  root_block_device {
    volume_size           = 8
    volume_type           = "gp3"
    delete_on_termination = true
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "ec2-pub-app-${local.name_suffix}-01"
  }
}

# ---------------- Jenkins EC2 (second public subnet) ----------------
resource "aws_instance" "jenkins" {
  ami                    = var.ami_id
  instance_type          = var.jenkins_instance_type
  subnet_id              = aws_subnet.public[1].id
  vpc_security_group_ids = [aws_security_group.jenkins.id]
  key_name               = aws_key_pair.main.key_name
  user_data              = file("${path.module}/scripts/jenkins-userdata.sh")

  root_block_device {
    volume_size           = 12
    volume_type           = "gp3"
    delete_on_termination = true
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "ec2-jenkins-${local.name_suffix}-01"
  }
}

# ---------------- Elastic IPs ----------------
resource "aws_eip" "jenkins" {
  instance = aws_instance.jenkins.id
  domain   = "vpc"

  tags = {
    Name = "eip-jenkins-${local.name_suffix}-01"
  }
}

resource "aws_eip" "public_app" {
  instance = aws_instance.public_app.id
  domain   = "vpc"

  tags = {
    Name = "eip-pub-app-${local.name_suffix}-01"
  }
}