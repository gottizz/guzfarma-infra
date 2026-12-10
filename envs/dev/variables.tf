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

# --- Interruptores de costo (en dev conviene apagarlos mientras se prueba) ---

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

# --- Datos que cada grupo debe completar en terraform.tfvars ---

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
  description = "Imagen de contenedor de la API. Debe apuntar a una etiqueta existente en ECR."
  type        = string
  default     = ""
}

variable "frontend_image" {
  description = "Imagen de contenedor del frontend."
  type        = string
  default     = "public.ecr.aws/nginx/nginx:stable"
}

variable "min_tasks" {
  description = "Tareas mínimas de ECS fuera del horario pico."
  type        = number
  default     = 2
}

variable "peak_min_tasks" {
  description = "Tareas mínimas durante el horario pico de fin de semana."
  type        = number
  default     = 4
}

variable "certificate_arn" {
  description = "ARN del certificado de ACM para el listener HTTPS del ALB. Vacío deja el ALB solo en HTTP."
  type        = string
  default     = ""
}
