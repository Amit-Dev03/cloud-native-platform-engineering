# 2. Terraform State, VPC, and Cloud NAT

## Purpose

Build an isolated, repeatable network foundation and a durable remote-state boundary.

```mermaid
flowchart TD
    State[Terraform] --> GCS[Versioned GCS bucket]
    State --> VPC[Custom VPC]
    VPC --> Subnet[Regional private subnet]
    Subnet --> Pods[Pod secondary range]
    Subnet --> Services[Service secondary range]
    Subnet --> NAT[Cloud NAT]
    NAT --> Internet[External APIs and registries]
```

## GCS Terraform state

Bucket names are globally unique:

```bash
export PROJECT_ID=<project-id>
export STATE_BUCKET="${PROJECT_ID}-tfstate"
gsutil mb -p "$PROJECT_ID" -c STANDARD -l asia-south1 "gs://${STATE_BUCKET}"
gsutil versioning set on "gs://${STATE_BUCKET}"
```

Backend example:

```hcl
terraform {
  backend "gcs" {
    bucket = "<project-id>-tfstate"
    prefix = "environments/dev"
  }
}
```

Initialize:

```bash
terraform init -reconfigure
terraform validate
terraform state list
```

Separate prefixes:

- `bootstrap/terraform.tfstate`
- `environments/dev/terraform.tfstate`

## Custom VPC

Plan non-overlapping CIDRs:

- Node subnet: `10.0.0.0/20`
- Pod range: `10.4.0.0/14`
- Service range: `10.8.0.0/20`
- GKE private master range: `172.16.0.0/28`

Private Google access lets private nodes reach Google APIs without public internet routes.

## Terraform resources

Create:

- Custom mode VPC
- Regional subnetwork
- Pod secondary range
- Service secondary range
- Cloud Router
- Cloud NAT
- Internal and health firewall rules
- Master authorized networks

The NAT provides egress. It does not provide ingress.

## Apply sequence

```bash
cd terraform/environments/dev
terraform fmt -recursive
terraform init -reconfigure
terraform validate
terraform plan -var-file=terraform.tfvars -out=dev.tfplan
terraform show dev.tfplan
terraform apply dev.tfplan
```

## Verification

```bash
gcloud compute networks subnets list --project <project-id>
gcloud compute routers list --project <project-id>
gcloud compute routers nats list --router=<router-name> --router-region=<region>
gcloud compute firewall-rules list --project <project-id>
gsutil versioning get "gs://<project-id>-tfstate"
```

## Troubleshooting

| Failure | Check |
|---|---|
| CIDR overlap | VPC, VPN, and peering ranges |
| Private nodes cannot pull images | Private Google access, NAT, DNS |
| Cloud NAT has no addresses | Subnet and NAT source range configuration |
| GKE API unreachable | Master authorized networks, private endpoint, VPN |
| Terraform state wrong | GCS bucket and prefix |
| Public load balancer missing | Subnet, firewall, Gateway, health checks |

## Proof of completion

- GCS state bucket is private and versioned.
- Bootstrap and dev prefixes are separate.
- VPC uses custom subnets.
- Pods and Services have secondary ranges.
- Cloud NAT is attached.
- Private Google access is enabled.

**Detailed source:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)
