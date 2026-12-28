data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "random_password" "jwt" {
  length  = 64
  special = false
}

resource "aws_key_pair" "main" {
  key_name   = "${var.project}-key"
  public_key = file(pathexpand(var.public_key_path))
}

resource "aws_instance" "app" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.app.id]
  key_name               = aws_key_pair.main.key_name
  iam_instance_profile   = aws_iam_instance_profile.app.name

  # Runs once at first boot: installs Docker, loads the database, starts the app.
  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    repo_url       = var.repo_url
    repo_branch    = var.repo_branch
    region         = var.region
    parameter_path = "${local.parameter_path}/app"
    db_host        = aws_db_instance.main.address
    db_name        = aws_db_instance.main.db_name
    db_user        = aws_db_instance.main.username
    db_password    = random_password.db.result
    jwt_secret     = random_password.jwt.result
  })
  user_data_replace_on_change = true

  root_block_device {
    volume_size = 16
    volume_type = "gp3"
    encrypted   = true
  }

  metadata_options {
    http_tokens = "required"
    # 2 instead of 1, otherwise the app inside the container cannot use the role.
    http_put_response_hop_limit = 2
  }

  tags = { Name = "${var.project}-app" }

  # The first boot needs internet access, the database, the role and the parameters.
  depends_on = [
    aws_route_table_association.public,
    aws_vpc_security_group_egress_rule.app_all,
    aws_vpc_security_group_ingress_rule.db_from_app,
    aws_iam_role_policy.app,
    aws_ssm_parameter.app,
  ]

  lifecycle {
    # Do not replace the server just because Amazon released a newer image.
    ignore_changes = [ami]
  }
}
