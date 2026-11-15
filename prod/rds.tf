resource "aws_db_subnet_group" "catalog" {
  name       = module.label_catalog.id
  subnet_ids = module.vpc.isolated_subnet_ids
}

# FIXME: own password without "$" because Catalog 1.6.2 expands $... in env values and mangles it; go back to manage_master_user_password once fixed upstream
ephemeral "random_password" "catalog_db" {
  length           = 32
  override_special = "!#%*()-_=+[]{}<>:?"
}

module "label_catalog_db_secret" {
  source  = "cloudposse/label/null"
  version = "0.25.0"

  context    = module.label_catalog.context
  attributes = ["db"]
}

resource "aws_secretsmanager_secret" "catalog_db" {
  name                    = module.label_catalog_db_secret.id
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "catalog_db" {
  secret_id                = aws_secretsmanager_secret.catalog_db.id
  secret_string_wo         = jsonencode({ password = ephemeral.random_password.catalog_db.result })
  secret_string_wo_version = 1
}

resource "aws_db_instance" "catalog" {
  identifier     = module.label_catalog.id
  engine         = "mysql"
  engine_version = "8.4"
  instance_class = "db.t4g.small"

  engine_lifecycle_support = "open-source-rds-extended-support-disabled"

  allocated_storage = 20
  storage_encrypted = true

  db_name  = "catalogdb"
  username = "catalog_user"

  password_wo         = ephemeral.random_password.catalog_db.result
  password_wo_version = 1

  db_subnet_group_name   = aws_db_subnet_group.catalog.name
  vpc_security_group_ids = [aws_security_group.rds.id]

  multi_az                = true
  publicly_accessible     = false
  backup_retention_period = 7
  copy_tags_to_snapshot   = true
  skip_final_snapshot     = true
}
