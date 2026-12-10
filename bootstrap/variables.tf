variable "project" {
  description = "Nombre corto del proyecto, se usa como prefijo de recursos."
  type        = string
  default     = "guzfarma"
}

variable "region" {
  description = "Región del bucket de estado. Ya existe en us-east-2 (cuenta 437187012215); los recursos del proyecto van en us-east-1."
  type        = string
  default     = "us-east-2"
}
