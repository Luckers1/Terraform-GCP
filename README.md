# Terraform + Ansible — GCP Homelab DevOps

A hands-on DevOps lab that provisions a web infrastructure stack on Google Cloud Platform (GCP) using Terraform and configures the compute instance with Ansible. It explores Infrastructure as Code (IaC), private database connectivity, object storage, and configuration management.

## Architecture

```text
GCP (us-central1)
└── Custom VPC (vpc-homelab)
    ├── Subnet (10.0.1.0/24) — us-central1
    │   └── Ubuntu 22.04 Compute Engine VM (e2-micro)
    │       └── Network tag: homelab-web
    ├── Private Service Access (service networking peering)
    │   └── Cloud SQL PostgreSQL 16 (db-f1-micro) — private IP
    ├── Cloud Storage bucket (private, versioned)
    ├── Firewall: fw-allow-ssh — port 22 (homelab-web tag)
    └── Firewall: fw-allow-http — port 80 (homelab-web tag)
```

After provisioning, Ansible configures the Compute Engine VM using these roles:

| Role | Purpose |
| --- | --- |
| `common` | Update packages and install essential tools and Google Cloud CLI. |
| `docker` | Install Docker CE and add the user to the docker group. |
| `nginx` | Install Nginx and create a welcome page. |
| `gcs_notify` | Generate a deployment log and upload it to Cloud Storage with gsutil. |

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.0
- [Ansible](https://docs.ansible.com/ansible/latest/installation_guide/) >= 2.12
- [Google Cloud CLI](https://cloud.google.com/sdk/docs/install), authenticated with `gcloud auth application-default login`.
- An SSH key pair (`~/.ssh/id_rsa` and `~/.ssh/id_rsa.pub` by default).
- A GCP project with billing configured, appropriate permissions and the required APIs enabled:
  - Compute Engine API
  - Cloud SQL Admin API
  - Cloud Storage API
  - Service Networking API

Enable these APIs in your own project if needed:

```bash
gcloud services enable compute.googleapis.com \
  sqladmin.googleapis.com \
  storage.googleapis.com \
  servicenetworking.googleapis.com \
  --project=YOUR_PROJECT_ID
```

## Getting started

### 1. Clone the repository

```bash
git clone https://github.com/Luckers1/Terraform-GCP.git
cd Terraform-GCP
```

### 2. Configure Terraform variables

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit the local variables file with your project ID, bucket name, database password and other settings. The Cloud Storage bucket name must be globally unique. Never commit credentials or real environment configuration.

### 3. Review and provision GCP resources

```bash
terraform init
terraform plan
terraform apply
```

Review the plan before applying it; provisioning resources can incur charges. The outputs include the VM external IP, bucket URL and Cloud SQL private IP. Allow time for the private service connection and database provisioning to complete.

### 4. Configure the Ansible inventory

```bash
cp ansible/inventory.ini.example ansible/inventory.ini
```

Replace the placeholder IP with the VM external IP from Terraform and verify SSH access.

### 5. Run Ansible

```bash
cd ansible
ansible-playbook -i inventory.ini playbook.yml
```

Ensure the deployment log upload has the required Cloud Storage permissions.

### 6. Clean up

```bash
cd ..
terraform destroy
```

Review the destruction plan, confirm only if you no longer need the resources, and check for retained database or bucket data and remaining billable resources.

## Repository structure

```text
.
├── main.tf                      # VPC, Compute Engine, Cloud Storage and Cloud SQL
├── variables.tf                 # Input variables
├── outputs.tf                   # VM IP, bucket URL and Cloud SQL IP
├── terraform.tfvars.example     # Example variables
├── .gitignore                    # Local state, variables, inventory and JSON exclusions
└── ansible/
    ├── playbook.yml              # Main playbook
    ├── inventory.ini.example     # Example inventory
    ├── group_vars/
    │   └── all.yml               # Global variables
    └── roles/
        ├── common/tasks/main.yml
        ├── docker/tasks/main.yml
        ├── nginx/
        │   ├── tasks/main.yml
        │   └── handlers/main.yml
        └── gcs_notify/tasks/main.yml
```

## Technology stack

- Terraform (Google provider ~> 5.0)
- Ansible
- Google Cloud VPC, Compute Engine, Cloud SQL PostgreSQL 16 and Cloud Storage
- Ubuntu 22.04 LTS
- Docker CE, Nginx and Google Cloud CLI

## Security and scope

- Keep credentials, database passwords, SSH private keys, actual IPs and Terraform state out of Git. The repository ignores JSON files to reduce the risk of committing service account keys. For production, use a secure remote state backend such as Cloud Storage.
- Cloud SQL uses Private Service Access and has no public IP. Cloud Storage uses uniform bucket-level access and versioning.
- Firewall rules target the VM by network tag. Restrict SSH ingress and review IAM permissions before public deployment.
- This is a learning lab, not a production-ready reference architecture. The documentation describes the repository configuration; a current cloud deployment is not claimed.
