#!/usr/bin/env bash

set -euo pipefail

ARGOCD_NAMESPACE="${ARGOCD_NAMESPACE:-argocd}"
ARGOCD_RELEASE="argocd"
ARGOCD_CHART_VERSION="10.20.4"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VALUES_FILE="${SCRIPT_DIR}/../argocd/values.yaml"

echo "========================================"
echo "Argo CD Installation"
echo "========================================"
echo "Namespace: $ARGOCD_NAMESPACE"
echo "Release: $ARGOCD_RELEASE"
echo "Chart Version: $ARGOCD_CHART_VERSION"

echo "Checking required CLI tools..."

for cmd in helm kubectl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: $cmd is not installed."
        exit 1
    fi
done

if [[ ! -f "$VALUES_FILE" ]]; then
    echo "ERROR: Values file not found: $VALUES_FILE"
    exit 1
fi

echo "Adding Argo Helm repository..."

helm repo add argo \
    https://argoproj.github.io/argo-helm \
    --force-update

helm repo update argo

echo "Installing or upgrading Argo CD..."

helm upgrade --install "$ARGOCD_RELEASE" argo/argo-cd \
    --version "$ARGOCD_CHART_VERSION" \
    --namespace "$ARGOCD_NAMESPACE" \
    --create-namespace \
    --values "$VALUES_FILE" \
    --wait \
    --wait-for-jobs \
    --timeout 20m

echo "Verifying Argo CD CRDs..."

for crd in \
    applications.argoproj.io \
    appprojects.argoproj.io \
    applicationsets.argoproj.io; do

    kubectl wait \
        --for=condition=Established \
        "crd/$crd" \
        --timeout=120s
done

echo "Verifying Argo CD deployments..."

for deployment in \
    argocd-server \
    argocd-repo-server \
    argocd-applicationset-controller \
    argocd-redis; do

    kubectl rollout status \
        "deployment/$deployment" \
        --namespace "$ARGOCD_NAMESPACE" \
        --timeout=300s
done

echo "Verifying Argo CD application controller..."

kubectl rollout status \
    statefulset/argocd-application-controller \
    --namespace "$ARGOCD_NAMESPACE" \
    --timeout=300s

echo "Displaying Helm release status..."

helm status "$ARGOCD_RELEASE" \
    --namespace "$ARGOCD_NAMESPACE"

echo "Displaying Argo CD pods..."

kubectl get pods \
    --namespace "$ARGOCD_NAMESPACE" \
    -o wide

echo "Displaying Argo CD services..."

kubectl get services \
    --namespace "$ARGOCD_NAMESPACE"

echo "========================================"
echo "Argo CD Installation: PASSED"
echo "========================================"
