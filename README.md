# terraform-aws-llm-platform

Terraform modules for a production LLM serving platform on AWS. EKS cluster with GPU node groups, vLLM-ready serving infrastructure, S3 lakehouse layout, IAM permission boundaries, Prometheus + Grafana observability stack, and security baseline.

---

## What This Provisions

```mermaid
flowchart TD
    subgraph VPC
        subgraph Private Subnets
            EKS[EKS Cluster\n+ GPU node groups]
            Milvus[Milvus\nvector database]
            RDS[(RDS Postgres\nmetadata)]
        end
        subgraph Public Subnet
            ALB[Application\nLoad Balancer]
        end
        NatGW[NAT Gateway]
    end
    S3[(S3\nModel artifacts\n+ Lakehouse)]
    ECR[(ECR\nContainer registry)]
    ALB --> EKS
    EKS --> S3
    EKS --> ECR
    EKS --> NatGW
    NatGW --> Internet[(OpenAI / Cohere\nAPIs)]
```

---

## Module Structure

```
modules/
├── networking/     # VPC, subnets, NAT gateway, VPC endpoints
├── eks-gpu/        # EKS cluster + GPU/CPU node groups + Karpenter
├── s3-lakehouse/   # S3 bucket layout for model artifacts and data
├── iam-boundaries/ # Permission boundaries for all IAM roles
├── observability/  # Prometheus, Grafana, Loki on EKS
└── llm-serving/    # vLLM Helm chart + HPA + PodDisruptionBudget
```

---

## Examples

### Minimal (dev/staging)

Single GPU node, no HA, lowest cost (~$500/month).

```bash
cd examples/minimal
terraform init && terraform apply
```

Provisions: EKS (1 node, g5.xlarge), no Milvus (use pgvector on RDS), minimal observability.

### Production

HA EKS with serving + training node groups, Milvus, full observability. ~$2,500/month.

```bash
cd examples/production
cp terraform.tfvars.example terraform.tfvars  # fill in
terraform init && terraform apply
```

### Multi-tenant

Production + per-tenant IAM isolation, namespace-level network policies, separate Milvus collections. ~$3,200/month.

---

## Cost Estimate (Production Example)

| Resource | Spec | Monthly |
|---|---|---|
| EKS control plane | | $73 |
| Serving node group | 2x g5.12xlarge on-demand | $1,846 |
| Training node group | Karpenter spot (avg 20% utilization) | $360 |
| CPU node group | 3x c5.2xlarge | $408 |
| RDS Postgres | db.r5.large Multi-AZ | $312 |
| Milvus S3 storage | 100GB | $3 |
| NAT Gateway | | $90 |
| ALB | | $25 |
| ECR | | $10 |
| CloudWatch + Prometheus | | $45 |
| **Total** | | **~$3,172/month** |

---

## Security Baseline

- All EKS nodes in private subnets; no direct internet access
- IAM permission boundaries on all roles — prevents privilege escalation
- Pod-level IAM via IRSA (no EC2 instance profile credentials)
- EKS control plane endpoint is private-only in production example
- S3 buckets: block all public access, server-side encryption (SSE-S3)
- RDS: encrypted at rest, no public accessibility, security group allows only EKS nodes
- Network policies: deny all ingress by default, explicit allow for inter-service communication
- See [docs/security-baseline.md](docs/security-baseline.md) for full hardening checklist

---

## One-Command Deploy (Minimal)

```bash
make deploy-minimal AWS_REGION=us-east-1 CLUSTER_NAME=llm-platform-dev
```

---

## Repository Structure

```
.
├── modules/
│   ├── networking/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── eks-gpu/
│   │   ├── main.tf            # EKS cluster + Karpenter
│   │   ├── nodepool.tf        # GPU + CPU NodePools
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── s3-lakehouse/
│   ├── iam-boundaries/
│   ├── observability/
│   └── llm-serving/
├── examples/
│   ├── minimal/
│   │   ├── main.tf
│   │   └── terraform.tfvars.example
│   ├── production/
│   └── multi-tenant/
├── tests/
│   └── terratest/             # Go-based integration tests
├── adr/
│   └── 0001-module-hierarchy.md
├── docs/
│   ├── architecture.md
│   ├── security-baseline.md
│   └── cost-estimate.md
└── Makefile
```

---

## ADR

- [0001 — Module hierarchy](adr/0001-module-hierarchy.md) — why three-tier over flat modules

---

## License

Apache-2.0
