output "vm_external_ip" {
  description = "IP externo da instância Compute Engine"
  value       = google_compute_instance.web.network_interface[0].access_config[0].nat_ip
}

output "vm_name" {
  description = "Nome da instância Compute Engine"
  value       = google_compute_instance.web.name
}

output "gcs_bucket_name" {
  description = "Nome do bucket Cloud Storage criado"
  value       = google_storage_bucket.assets.name
}

output "gcs_bucket_url" {
  description = "URL do bucket Cloud Storage"
  value       = google_storage_bucket.assets.url
}

output "cloudsql_private_ip" {
  description = "IP privado do Cloud SQL PostgreSQL"
  value       = google_sql_database_instance.postgres.private_ip_address
}

output "cloudsql_connection_name" {
  description = "Connection name do Cloud SQL (para Cloud SQL Proxy)"
  value       = google_sql_database_instance.postgres.connection_name
}
