#!/usr/bin/env bash

set -euo pipefail

ARGOCD_NAMESPACE="argocd"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

echo "========================================"
echo "Platform Configuration"
echo "========================================"

echo "Checking required CLI tools..."

if ! command -v kubectl >/dev/null 2>&1; then
    echo "ERROR: kubectl is not installed."
    exit 1
fi

echo "Verifying required manifest files..."

for file in \
    platform/namespaces/namespaces.yaml \
    k8s/ingressclassparams.yaml \
    k8s/ingressclass.yaml \
    argocd/appproject.yaml \
    argocd/applicationset.yaml; do

    if [[ ! -f "$REPO_ROOT/$file" ]]; then
        echo "ERROR: Missing manifest: $file"
        exit 1
    fi

    echo "FOUND: $file"
done

echo "Creating application namespaces..."

kubectl apply \
    -f "$REPO_ROOT/platform/namespaces/namespaces.yaml"

echo "Waiting for EKS IngressClassParams CRD..."

kubectl wait \
    --for=condition=Established \
    crd/ingressclassparams.eks.amazonaws.com \
    --timeout=300s

echo "Configuring shared ALB parameters..."

kubectl apply \
    -f "$REPO_ROOT/k8s/ingressclassparams.yaml"

echo "Configuring ALB IngressClass..."

kubectl apply \
    -f "$REPO_ROOT/k8s/ingressclass.yaml"

echo "Creating Argo CD AppProject..."

kubectl apply \
    -f "$REPO_ROOT/argocd/appproject.yaml"

echo "Creating Argo CD ApplicationSet..."

kubectl apply \
    -f "$REPO_ROOT/argocd/applicationset.yaml"

echo "Verifying application namespaces..."

kubectl get namespaces \
    my-web-app-dev \
    my-web-app-qa \
    my-web-app-prod

echo "Verifying ALB configuration..."

kubectl get ingressclassparams alb

kubectl get ingressclass alb

echo "Verifying Argo CD AppProject..."

kubectl get appprojects.argoproj.io \
    my-web-app-project \
    -n "$ARGOCD_NAMESPACE"

echo "Verifying Argo CD ApplicationSet..."

kubectl get applicationsets.argoproj.io \
    my-web-app-appset \
    -n "$ARGOCD_NAMESPACE"

echo "Waiting for ApplicationSet to generate applications..."

for env in dev qa prod; do
    APP_NAME="my-web-app-$env"
    APP_FOUND=false

    for attempt in {1..60}; do
        if kubectl get applications.argoproj.io \
            "$APP_NAME" \
            -n "$ARGOCD_NAMESPACE" \
            --request-timeout=10s \
            >/dev/null 2>&1; then

            APP_FOUND=true
            echo "Application found: $APP_NAME"
            break
        fi

        echo "Waiting for $APP_NAME ($attempt/60)"
        sleep 10
    done

    if [[ "$APP_FOUND" != "true" ]]; then
        echo "ERROR: Application not generated: $APP_NAME"
        exit 1
    fi
done

echo "Verifying application synchronization policies..."

for env in dev qa prod; do
    APP_NAME="my-web-app-$env"

    AUTO_SYNC=$(kubectl get applications.argoproj.io \
        "$APP_NAME" \
        -n "$ARGOCD_NAMESPACE" \
        -o jsonpath='{.spec.syncPolicy.automated.enabled}')

    if [[ "$env" == "prod" ]]; then
        EXPECTED="false"
    else
        EXPECTED="true"
    fi

    if [[ "$AUTO_SYNC" != "$EXPECTED" ]]; then
        echo "ERROR: Unexpected sync policy for $APP_NAME"
        exit 1
    fi

    echo "$APP_NAME auto sync: $AUTO_SYNC"
done

echo "Waiting for DEV and QA applications..."

for env in dev qa; do
    APP_NAME="my-web-app-$env"
    APP_READY=false

    for attempt in {1..90}; do
        SYNC_STATUS=$(kubectl get applications.argoproj.io \
            "$APP_NAME" \
            -n "$ARGOCD_NAMESPACE" \
            --request-timeout=10s \
            -o jsonpath='{.status.sync.status}')

        HEALTH_STATUS=$(kubectl get applications.argoproj.io \
            "$APP_NAME" \
            -n "$ARGOCD_NAMESPACE" \
            --request-timeout=10s \
            -o jsonpath='{.status.health.status}')

        echo "$APP_NAME: Sync=$SYNC_STATUS Health=$HEALTH_STATUS ($attempt/90)"

        if [[ "$SYNC_STATUS" == "Synced" && \
              "$HEALTH_STATUS" == "Healthy" ]]; then

            APP_READY=true
            break
        fi

        sleep 10
    done

    if [[ "$APP_READY" != "true" ]]; then
        echo "ERROR: Application not ready: $APP_NAME"

        kubectl describe applications.argoproj.io \
            "$APP_NAME" \
            -n "$ARGOCD_NAMESPACE" || true

        exit 1
    fi
done

echo "PROD application verified. Manual sync preserved."

echo "Displaying Argo CD applications..."

kubectl get applications.argoproj.io \
    -n "$ARGOCD_NAMESPACE"

echo "========================================"
echo "Platform Configuration: PASSED"
echo "========================================"
