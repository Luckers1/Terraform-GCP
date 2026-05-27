# ============================================================
# 1. Configuração do Terraform e Provider GCP
# ============================================================
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

# ============================================================
# 2. VPC e Subnet
# ============================================================
resource "google_compute_network" "vpc" {
  name                    = "vpc-homelab"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "public" {
  name          = "subnet-public"
  ip_cidr_range = "10.0.1.0/24"
  region        = var.region
  network       = google_compute_network.vpc.id
}

# Subnet privada para o Cloud SQL via Private Service Access
resource "google_compute_global_address" "private_ip_range" {
  name          = "private-ip-range-homelab"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.vpc.id
}

resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = google_compute_network.vpc.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_range.name]
}

# ============================================================
# 3. Firewall Rules
# ============================================================

# Permite SSH de qualquer lugar (via tag)
resource "google_compute_firewall" "allow_ssh" {
  name    = "fw-allow-ssh"
  network = google_compute_network.vpc.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["homelab-web"]
}

# Permite HTTP de qualquer lugar (via tag)
resource "google_compute_firewall" "allow_http" {
  name    = "fw-allow-http"
  network = google_compute_network.vpc.name

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["homelab-web"]
}

# ============================================================
# 4. Compute Engine — Ubuntu 22.04
# ============================================================
resource "google_compute_instance" "web" {
  name         = var.instance_name
  machine_type = var.machine_type
  zone         = var.zone

  tags = ["homelab-web"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = 20
      type  = "pd-ssd"
    }
  }

  network_interface {
    network    = google_compute_network.vpc.id
    subnetwork = google_compute_subnetwork.public.id

    access_config {
      # IP externo efêmero (deixar vazio = GCP atribui automaticamente)
    }
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${file(var.ssh_public_key_path)}"
  }

  labels = {
    environment = "dev-homelab"
    managed-by  = "terraform"
  }
}

# ============================================================
# 5. Cloud Storage Bucket — Armazenamento de Assets
# ============================================================
resource "google_storage_bucket" "assets" {
  name          = var.gcs_bucket_name
  location      = var.region
  force_destroy = true

  versioning {
    enabled = true
  }

  uniform_bucket_level_access = true

  labels = {
    environment = "dev-homelab"
    managed-by  = "terraform"
  }
}

# ============================================================
# 6. Cloud SQL — PostgreSQL em Rede Privada
# ============================================================
resource "google_sql_database_instance" "postgres" {
  name             = "cloudsql-homelab-postgres"
  database_version = "POSTGRES_16"
  region           = var.region

  depends_on = [google_service_networking_connection.private_vpc_connection]

  settings {
    tier = "db-f1-micro"

    ip_configuration {
      ipv4_enabled                                  = false
      private_network                               = google_compute_network.vpc.id
      enable_private_path_for_google_cloud_services = true
    }

    backup_configuration {
      enabled = false
    }
  }

  deletion_protection = false
}

resource "google_sql_database" "database" {
  name     = var.db_name
  instance = google_sql_database_instance.postgres.name
}

resource "google_sql_user" "user" {
  name     = var.db_username
  instance = google_sql_database_instance.postgres.name
  password = var.db_password
}
