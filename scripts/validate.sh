#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "== Terraform format check =="
terraform -chdir=terraform/environments/dev fmt -check -recursive

echo "== Terraform init/validate (backend must be configured) =="
terraform -chdir=terraform/environments/dev init -backend-config=backend.hcl -input=false
terraform -chdir=terraform/environments/dev validate

echo "== Helm template =="
helm template sample-app helm/sample-app --namespace sample-app >/tmp/sample-app-rendered.yaml

echo "== YAML parse (requires yq v4) =="
find gitops networking security reliability -name '*.yaml' -print0 \
  | while IFS= read -r -d '' file; do yq e '.' "$file" >/dev/null; done

echo "Validation checks completed. This does not prove cloud or cluster runtime behavior."
