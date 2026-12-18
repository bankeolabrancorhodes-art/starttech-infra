#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$(cd "$SCRIPT_DIR/../terraform" && pwd)"

cd "$TERRAFORM_DIR"

terraform fmt -recursive
terraform init
terraform validate
terraform plan -out=tfplan

echo "Terraform validation and plan completed."
echo "Review the plan before applying infrastructure."
echo "To deploy, run: terraform apply tfplan"
