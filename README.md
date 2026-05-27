# Terraform + Ansible — GCP Homelab DevOps

Projeto de estudo DevOps que provisiona uma stack web completa no Google Cloud Platform com Terraform e a configura automaticamente com Ansible.

## Arquitetura

```
GCP (us-central1)
└── VPC Customizada (vpc-homelab)
    ├── Subnet Pública (10.0.1.0/24) — us-central1
    │   └── Compute Engine Ubuntu 22.04 (e2-micro)
    │       └── Tag: homelab-web
    ├── Private Service Access (peering com servicenetworking.googleapis.com)
    │   └── Cloud SQL PostgreSQL 16 (db-f1-micro) — IP privado
    ├── Cloud Storage Bucket (privado, versionado)
    ├── Firewall: fw-allow-ssh   → porta 22 (tag: homelab-web)
    └── Firewall: fw-allow-http  → porta 80 (tag: homelab-web)
```

Após o provisionamento, o Ansible configura a VM com:

| Role | O que faz |
|---|---|
| `common` | Atualiza pacotes, instala ferramentas essenciais e Google Cloud CLI |
| `docker` | Instala Docker CE e adiciona o usuário ao grupo docker |
| `nginx` | Instala Nginx e cria página de boas-vindas |
| `gcs_notify` | Gera log de deploy e envia para o Cloud Storage via `gsutil` |

## Pré-requisitos

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.0
- [Ansible](https://docs.ansible.com/ansible/latest/installation_guide/) >= 2.12
- [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) autenticado (`gcloud auth application-default login`)
- Par de chaves SSH gerado em `~/.ssh/id_rsa` e `~/.ssh/id_rsa.pub`
- Projeto GCP criado com as seguintes APIs habilitadas:
  - Compute Engine API
  - Cloud SQL Admin API
  - Cloud Storage API
  - Service Networking API

### Habilitando as APIs necessárias

```bash
gcloud services enable compute.googleapis.com \
  sqladmin.googleapis.com \
  storage.googleapis.com \
  servicenetworking.googleapis.com \
  --project=SEU_PROJECT_ID
```

## Como usar

### 1. Clone o repositório

```bash
git clone https://github.com/seu-usuario/Terraform-GCP.git
cd Terraform-GCP
```

### 2. Configure as variáveis do Terraform

```bash
cp terraform.tfvars.example terraform.tfvars
# Edite terraform.tfvars com seu project_id, nome do bucket e senha do banco
```

> ⚠️ O nome do Cloud Storage bucket deve ser **globalmente único**.

### 3. Provisione a infraestrutura

```bash
terraform init
terraform plan
terraform apply
```

Os outputs exibirão o IP externo da VM, a URL do bucket e o IP privado do Cloud SQL.

> ⏱️ O Cloud SQL e o Private Service Access demoram cerca de 10-15 minutos.

### 4. Configure o inventário do Ansible

```bash
cp ansible/inventory.ini.example ansible/inventory.ini
# Substitua <IP_EXTERNO_VM> pelo IP exibido no output do Terraform
```

### 5. Execute o playbook Ansible

```bash
cd ansible
ansible-playbook -i inventory.ini playbook.yml
```

### 6. Destrua os recursos ao terminar

```bash
cd ..
terraform destroy
```

> ⚠️ Lembre-se de destruir os recursos para evitar cobranças inesperadas no GCP.

## Estrutura do projeto

```
.
├── main.tf                              # VPC, Compute Engine, Cloud Storage, Cloud SQL
├── variables.tf                         # Definição de variáveis
├── outputs.tf                           # IP da VM, bucket URL, IP do Cloud SQL
├── terraform.tfvars.example             # Template de variáveis
├── .gitignore                           # Exclui tfstate, tfvars, inventory.ini, *.json
└── ansible/
    ├── playbook.yml                     # Playbook principal
    ├── inventory.ini.example            # Template de inventário
    ├── group_vars/
    │   └── all.yml                      # Variáveis globais
    └── roles/
        ├── common/tasks/main.yml        # Pacotes + gcloud CLI
        ├── docker/tasks/main.yml        # Docker CE
        ├── nginx/
        │   ├── tasks/main.yml           # Nginx + página de boas-vindas
        │   └── handlers/main.yml        # Handler restart
        └── gcs_notify/tasks/main.yml    # Envia log de deploy para o GCS
```

## Tecnologias

- **Terraform** — IaC para provisionar recursos no GCP (`hashicorp/google ~> 5.0`)
- **Ansible** — Configuration Management com 4 roles
- **GCP Compute Engine** — VM Ubuntu 22.04 LTS (e2-micro)
- **GCP Cloud Storage** — Bucket privado e versionado para assets e logs
- **GCP Cloud SQL** — PostgreSQL 16 via Private Service Access
- **Docker** + **Nginx** — Configurados via Ansible

## Segurança

- Credenciais GCP, IPs e senhas **nunca** são commitados (ver `.gitignore`)
- O `.gitignore` exclui arquivos `*.json` para evitar commit acidental de Service Account keys
- O Cloud SQL usa **IP privado** via Private Service Access — sem exposição pública
- O bucket tem **acesso uniforme no nível do bucket** habilitado (sem ACLs individuais)
- Firewall rules aplicadas por **tag de instância** — granularidade por recurso
- Em produção, use [remote state](https://developer.hashicorp.com/terraform/language/state/remote) com GCS bucket para armazenar o tfstate
