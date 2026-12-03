#!/usr/bin/env bash

set -euo pipefail

AWS_REGION="${AWS_REGION:-us-east-1}"
EKS_CLUSTER_NAME="${EKS_CLUSTER_NAME:-my-web-app-eks}"

echo "========================================"
echo "EKS Cluster Verification"
echo "========================================"
echo "AWS Region: $AWS_REGION"
echo "EKS Cluster: $EKS_CLUSTER_NAME"

echo "Checking required CLI tools..."

for cmd in aws kubectl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: $cmd is not installed."
        exit 1
    fi
done

echo "Verifying AWS authentication..."

aws sts get-caller-identity

echo "Waiting for EKS cluster to become ACTIVE..."

aws eks wait cluster-active \
    --name "$EKS_CLUSTER_NAME" \
    --region "$AWS_REGION"

echo "Retrieving EKS cluster information..."

aws eks describe-cluster \
    --name "$EKS_CLUSTER_NAME" \
    --region "$AWS_REGION" \
    --query 'cluster.{Name:name,Status:status,Version:version}' \
    --output table

echo "Configuring kubeconfig..."

aws eks update-kubeconfig \
    --name "$EKS_CLUSTER_NAME" \
    --region "$AWS_REGION"

echo "Verifying Kubernetes API readiness..."

API_READY=false

for attempt in {1..30}; do
    if kubectl --request-timeout=10s get --raw='/readyz'; then
        API_READY=true
        break
    fi

    echo "API not ready. Attempt $attempt/30"
    sleep 10
done

if [[ "$API_READY" != "true" ]]; then
    echo "ERROR: Kubernetes API is not ready."
    exit 1
fi

echo
echo "Verifying Kubernetes authorization..."

if ! kubectl auth can-i create namespaces --quiet; then
    echo "ERROR: Namespace creation is not authorized."
    exit 1
fi

if ! kubectl auth can-i create customresourcedefinitions.apiextensions.k8s.io --quiet; then
    echo "ERROR: CRD creation is not authorized."
    exit 1
fi

echo "Displaying Kubernetes version..."

kubectl version

echo "Displaying Kubernetes nodes..."

kubectl get nodes -o wide

echo "Displaying Kubernetes namespaces..."

kubectl get namespaces

echo "========================================"
echo "EKS Cluster Verification: PASSED"
echo "========================================"
