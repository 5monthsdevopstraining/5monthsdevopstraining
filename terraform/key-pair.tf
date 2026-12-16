resource "aws_key_pair" "main" {
  key_name   = "kp-${local.name_suffix}-01"
  public_key = file(pathexpand(var.public_key_path))

  tags = {
    Name = "kp-${local.name_suffix}-01"
  }
}