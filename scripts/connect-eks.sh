#!/usr/bin/env bash
set -euo pipefail
CLUSTER="${1:-cnpe-dev-eks}"
REGION="${AWS_REGION:-ap-south-1}"
aws eks update-kubeconfig --region "$REGION" --name "$CLUSTER"
kubectl get nodes -o wide
