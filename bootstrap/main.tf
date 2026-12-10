# Bootstrap del estado remoto de Terraform.
# Se aplica UNA sola vez, con estado local, antes que cualquier entorno.
# Crea el bucket S3 donde vivirá el terraform.tfstate de envs/dev.
# El bloqueo del estado usa el lockfile nativo de S3 (Terraform >= 1.10),
# así que no hace falta una tabla DynamoDB.

terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
      Component = "bootstrap"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  bucket_name = "${var.project}-tfstate-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket" "tfstate" {
  #checkov:skip=CKV2_AWS_62:El bucket solo guarda el estado de Terraform; no hay procesos que reaccionen a sus eventos.
  #checkov:skip=CKV_AWS_145:El estado ya está cifrado con SSE-S3 (AES256); una llave KMS solo para el backend agrega costo sin cambiar el riesgo en dev.
  #checkov:skip=CKV_AWS_18:El logging de acceso S3 requiere un segundo bucket que genera costos; la trazabilidad se cubre con CloudTrail a nivel de cuenta.
  #checkov:skip=CKV_AWS_144:La replicación entre regiones duplica el costo de almacenamiento; el entorno de desarrollo acepta un RPO de 24 horas.

  bucket = local.bucket_name

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Borra versiones antiguas del estado a los 90 días y subidas incompletas a los 7.
resource "aws_s3_bucket_lifecycle_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    id     = "limpiar-versiones-antiguas"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 90
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.tfstate]
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket                  = aws_s3_bucket.tfstate.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
