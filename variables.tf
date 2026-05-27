variable "project_id" {
  description = "ID do projeto no Google Cloud"
  type        = string
}

variable "region" {
  description = "Região GCP onde os recursos serão criados"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Zona GCP da instância Compute Engine"
  type        = string
  default     = "us-central1-a"
}

variable "instance_name" {
  description = "Nome da instância Compute Engine"
  type        = string
  default     = "vm-devops-lab"
}

variable "machine_type" {
  description = "Tipo de máquina do Compute Engine"
  type        = string
  default     = "e2-micro"
}

variable "ssh_user" {
  description = "Usuário SSH da instância"
  type        = string
  default     = "devops"
}

variable "ssh_public_key_path" {
  description = "Caminho para a chave pública SSH"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "gcs_bucket_name" {
  description = "Nome do bucket Cloud Storage (deve ser globalmente único)"
  type        = string
  default     = "homelab-assets-devops-gcp"
}

variable "db_name" {
  description = "Nome do banco de dados PostgreSQL"
  type        = string
  default     = "homelabdb"
}

variable "db_username" {
  description = "Usuário administrador do Cloud SQL"
  type        = string
  default     = "dbadmin"
}

variable "db_password" {
  description = "Senha do banco de dados Cloud SQL (use terraform.tfvars, nunca commite)"
  type        = string
  sensitive   = true
}
