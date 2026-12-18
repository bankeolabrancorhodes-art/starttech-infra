# StartTech Enterprise Infrastructure
## Assessment 2 – Enterprise CI/CD on Amazon EKS

## 1. Project Overview

This repository contains the Terraform infrastructure for the StartTech enterprise CI/CD assessment.

The solution provisions the AWS infrastructure required to host a React frontend and Go REST API backend on Amazon EKS, with Redis caching, MongoDB Atlas integration, Amazon S3 frontend storage, Amazon ECR image storage, an Application Load Balancer and Amazon CloudFront.

Infrastructure is defined as code using reusable Terraform modules.

## 2. Solution Architecture

The infrastructure is designed around the following request flow:

### Frontend requests
1. A user accesses the application through the CloudFront distribution.
2. CloudFront retrieves frontend assets from the private S3 bucket.
3. Origin Access Control (OAC) authorises CloudFront to access the S3 bucket without making the bucket public.
4. CloudFront serves the React single-page application.

### Backend API requests
1. The frontend sends API requests using relative paths beginning with `/api/v1/`.
2. CloudFront routes `/api/*` requests to the Application Load Balancer.
3. The ALB forwards requests to the EKS worker nodes through NodePort 30080.
4. The Kubernetes Service forwards traffic to the Go backend container on port 8080.
5. The backend communicates with Redis on port 6379 and MongoDB Atlas using the configured connection URI.

## 3. Repository Structure

```text
starttech-infra/
├── .github/
│   └── workflows/
│       └── infrastructure-deploy.yml
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── terraform.tfvars.example
│   └── modules/
│       ├── networking/
│       ├── eks/
│       ├── storage/
│       ├── cdn/
│       ├── database/
│       └── load-balancer/
├── scripts/
│   └── deploy-infrastructure.sh
└── README.md
```

## 4. Infrastructure Components

### 4.1 Networking

Terraform provisions:

- VPC named `starttech-vpc`.
- VPC CIDR block `10.0.0.0/16`.
- Two public subnets across two Availability Zones.
- Two private subnets across two Availability Zones.
- Internet Gateway for public subnet connectivity.
- Public route table with a default route to the Internet Gateway.
- Kubernetes subnet discovery tags:
  - Public subnets: `kubernetes.io/role/elb = 1`
  - Private subnets: `kubernetes.io/role/internal-elb = 1`

NAT Gateway is disabled by default to avoid unnecessary charges. Private EKS worker nodes will require NAT or suitable VPC endpoints and other outbound connectivity before live deployment.

### 4.2 Amazon EKS

The EKS module provisions:

- Cluster name: `starttech-cluster`.
- Kubernetes version: configured through Terraform variables, with a minimum assessment requirement of version 1.34.
- Managed node group: `starttech-node-group`.
- Instance type: `t3.medium`.
- Desired node count: 2.
- Minimum node count: 2.
- Maximum node count: 3.
- Private subnet placement.
- IAM role for the EKS control plane.
- Separate IAM role for worker nodes.

The worker-node IAM role attaches:

- `AmazonEKSWorkerNodePolicy`
- `AmazonEC2ContainerRegistryReadOnly`
- `AmazonEKS_CNI_Policy`

The control-plane IAM role attaches:

- `AmazonEKSClusterPolicy`

The EKS API endpoint supports private and public access. Public endpoint access should be restricted appropriately before production deployment.

### 4.3 Storage and Container Registry

The storage module provisions:

**Amazon S3**
- Private frontend bucket.
- Bucket name pattern: `starttech-frontend-bucket-<unique-suffix>`.
- S3 Block Public Access enabled.
- Bucket ownership controls enabled.
- CloudFront access through Origin Access Control.

**Amazon ECR**
- Repository name: `starttech-backend-api`.
- Immutable image tags.
- Image scanning on push.
- AES-256 encryption.

The S3 bucket suffix must be globally unique. Replace the example suffix before deployment.

### 4.4 Amazon ElastiCache Redis

The database module provisions:

- Redis cluster identifier: `starttech-redis`.
- Engine: Redis.
- Instance type: `cache.t3.micro`.
- One cache node.
- Port: `6379`.
- Private subnet group.
- Security group restricting inbound Redis traffic to the EKS cluster security group.

MongoDB is provided through MongoDB Atlas and is configured in the application through the `MONGO_URI` environment variable. MongoDB Atlas is not provisioned by this Terraform configuration.

### 4.5 Application Load Balancer

The load-balancer module provisions:

- Internet-facing Application Load Balancer.
- Public subnet placement.
- HTTP listener on port 80.
- Backend target group using instance targets.
- Target port: `30080`.
- Health-check endpoint: `/ping`.
- Auto Scaling Group attachment to the EKS managed node group.

The Kubernetes backend Service uses NodePort 30080 to receive traffic forwarded by the ALB.

The ALB-to-worker security-group rule allows TCP traffic on port 30080 from the ALB security group.

### 4.6 Amazon CloudFront

One CloudFront distribution is configured with two origins.

| Configuration | Value |
|---|---|
| S3 origin ID | `S3-Frontend` |
| Backend origin ID | `ALB-Backend` |
| Default origin | S3 frontend bucket |
| API origin | Application Load Balancer |
| S3 access | Origin Access Control |
| Viewer protocol | Redirect HTTP to HTTPS |

**Default behaviour**

- Path pattern: `*`
- Origin: `S3-Frontend`
- Viewer protocol policy: `redirect-to-https`
- Caching enabled for frontend assets.

**API behaviour**

- Path pattern: `/api/*`
- Origin: `ALB-Backend`
- Viewer protocol policy: `redirect-to-https`
- Caching disabled.
- Minimum TTL: 0.
- Default TTL: 0.
- Maximum TTL: 0.
- All viewer headers, cookies and query strings forwarded.

**SPA error handling**

CloudFront custom error responses are configured:

- HTTP 403 redirects internally to `/index.html` with response code 200.
- HTTP 404 redirects internally to `/index.html` with response code 200.

This supports React single-page application routing.

## 5. Terraform Configuration

The root Terraform configuration calls the following modules:

| Module | Responsibility |
|---|---|
| networking | VPC, subnets, route tables and Internet Gateway |
| eks | EKS cluster, IAM roles and managed node group |
| storage | S3 frontend bucket and ECR repository |
| database | ElastiCache Redis and security groups |
| load-balancer | ALB, listener and target group |
| cdn | CloudFront distribution, origins and OAC |

### Input variables

Terraform variables are defined in `variables.tf`.

The example configuration is provided in:

`terraform/terraform.tfvars.example`

Before deployment:

1. Copy the example file to `terraform.tfvars`.
2. Set the AWS region.
3. Configure a globally unique S3 bucket suffix.
4. Review Availability Zones and subnet CIDRs.
5. Review NAT Gateway and connectivity requirements.

Do not commit the actual `terraform.tfvars` file.

## 6. Prerequisites

The following tools are required:

- Git
- Terraform 1.5 or later
- AWS CLI
- An AWS account
- AWS credentials with appropriate deployment permissions

For application deployment, the following are also required:

- Docker
- kubectl
- Go
- Node.js and npm

## 7. Infrastructure Validation

Run the following commands from the Terraform directory:

```bash
terraform fmt -recursive
terraform init
terraform validate
terraform plan
```

These commands format, initialise, validate and preview the infrastructure configuration.

The plan must be reviewed before any resources are created or modified.

## 8. Infrastructure Deployment

The deployment helper is located at:

`scripts/deploy-infrastructure.sh`

It performs:

1. Terraform formatting.
2. Terraform initialisation.
3. Terraform validation.
4. Terraform planning.

It does not automatically apply the plan.

After reviewing the plan and approving the estimated costs, infrastructure can be deployed manually:

```bash
cd terraform
terraform apply
```

To remove provisioned resources after use:

```bash
terraform destroy
```

Both `apply` and `destroy` require deliberate approval. Terraform destroy permanently removes the managed resources and may affect dependent services or data.

## 9. Infrastructure CI/CD Workflow

Workflow file:

`.github/workflows/infrastructure-deploy.yml`

The workflow runs when relevant Terraform files are changed in a push or pull request targeting the `main` branch. It can also be started manually.

The workflow performs:

1. Repository checkout.
2. Terraform setup.
3. Recursive formatting verification.
4. Terraform initialisation without configuring a remote backend.
5. Terraform validation.

The workflow is validation-only. It does not authenticate to AWS or execute `terraform apply`.

This prevents automated infrastructure creation and unexpected AWS charges.

## 10. Security Considerations

The infrastructure applies the following security controls:

- S3 Block Public Access.
- CloudFront Origin Access Control for private S3 content.
- Separate IAM roles for the EKS control plane and worker nodes.
- Managed IAM policies for required EKS operations.
- Security-group restrictions for ALB-to-worker and EKS-to-Redis traffic.
- Private subnet placement for EKS worker nodes and Redis.
- ECR image scanning on push.
- Immutable ECR image tags.

Application secrets, including MongoDB credentials and JWT signing secrets, must be stored securely and supplied to Kubernetes through protected configuration mechanisms.

Never commit AWS access keys, credentials, passwords, production connection strings, Kubernetes secrets or Terraform state files to source control.

## 11. Cost Management

The infrastructure contains AWS services that incur charges, including:

- Amazon EKS cluster.
- EC2 worker nodes.
- Application Load Balancer.
- ElastiCache Redis.
- CloudFront.
- S3 and ECR storage and data transfer.

NAT Gateway is disabled by default to reduce costs.

A live deployment should only proceed after reviewing the AWS pricing implications, network connectivity requirements and remaining account credits.

No infrastructure is created by running Terraform formatting, initialisation, validation or planning commands.

## 12. Assessment Requirements Mapping

| Assessment requirement | Implementation location |
|---|---|
| VPC `starttech-vpc` | `modules/networking/` |
| Two public subnets | `modules/networking/` |
| Two private subnets | `modules/networking/` |
| Kubernetes subnet tags | `modules/networking/` |
| EKS cluster `starttech-cluster` | `modules/eks/` |
| Managed node group `starttech-node-group` | `modules/eks/` |
| Minimum two t3.medium workers | `modules/eks/` |
| Required EKS IAM policies | `modules/eks/` |
| Private frontend S3 bucket | `modules/storage/` |
| ECR `starttech-backend-api` | `modules/storage/` |
| Redis `starttech-redis` | `modules/database/` |
| ALB backend routing | `modules/load-balancer/` |
| CloudFront S3 and ALB origins | `modules/cdn/` |
| CloudFront API caching disabled | `modules/cdn/` |
| CloudFront SPA error responses | `modules/cdn/` |
| Infrastructure CI workflow | `.github/workflows/infrastructure-deploy.yml` |
| Infrastructure deployment helper | `scripts/deploy-infrastructure.sh` |

## 13. Current Implementation Status

Terraform initialisation and validation have succeeded locally.

The Terraform plan currently reports:

- 37 resources to add.
- 0 resources to change.
- 0 resources to destroy.

This is a proposed plan only. It does not mean that AWS infrastructure has been deployed.

Further live AWS verification, including EKS node connectivity, ALB target health, Redis connectivity, CloudFront origin behaviour and application integration, remains outstanding until deployment is approved.
