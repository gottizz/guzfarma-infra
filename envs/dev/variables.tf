variable "project" {
  description = "Nombre corto del proyecto."
  type        = string
  default     = "guzfarma"
}

variable "environment" {
  description = "Nombre del entorno."
  type        = string
  default     = "dev"
}

variable "region" {
  description = "Región de AWS."
  type        = string
  default     = "us-east-1"
}

variable "single_nat_gateway" {
  description = "true = una sola NAT Gateway (ahorra ~32 USD/mes)."
  type        = bool
  default     = true
}

variable "enable_interface_endpoints" {
  description = "Crear los Interface Endpoints (cada uno cobra por hora y por AZ)."
  type        = bool
  default     = false
}

variable "db_multi_az" {
  description = "Standby de RDS en la otra AZ (duplica el costo de la base)."
  type        = bool
  default     = false
}

variable "db_deletion_protection" {
  description = "Protección contra borrado de la base."
  type        = bool
  default     = false
}

variable "ses_sender_email" {
  description = "Correo remitente de las confirmaciones (se verifica en SES)."
  type        = string
}

variable "admin_email" {
  description = "Correo que recibe alertas de stock y alarmas."
  type        = string
}

variable "lab_role_arn" {
  description = "ARN del rol existente si la cuenta no permite crear roles IAM (AWS Academy: LabRole). null = crear roles."
  type        = string
  default     = null
}

variable "api_image" {
  description = "Imagen de la API (puerto 8080), p. ej. <ecr_api_url>:<tag>. Vacío = imagen de prueba."
  type        = string
  default     = ""
}

variable "frontend_image" {
  description = "Imagen del frontend nginx (puerto 80)."
  type        = string
  default     = "public.ecr.aws/nginx/nginx:stable"
}

variable "min_tasks" {
  description = "Mínimo de tareas ECS en horario normal."
  type        = number
  default     = 1
}

variable "peak_min_tasks" {
  description = "Mínimo de tareas ECS en fines de semana y fin de mes."
  type        = number
  default     = 2
}

variable "certificate_arn" {
  description = "ARN del certificado ACM regional para HTTPS en el ALB. Vacío = solo listener HTTP 80 (el laboratorio no tiene dominio)."
  type        = string
  default     = ""
}

variable "reserve_lambda_concurrency" {
  description = "Reserva concurrencia para notif (5) y stock-monitor (1). Requiere una cuenta con límite mayor a 10 ejecuciones simultáneas; las cuentas nuevas no lo permiten."
  type        = bool
  default     = false
}
