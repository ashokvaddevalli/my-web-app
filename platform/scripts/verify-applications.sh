#!/usr/bin/env bash

set -euo pipefail

DOMAIN="ashokvaddevalli.xyz"
ARGOCD_NAMESPACE="argocd"

echo "========================================"
echo "Application Health Verification"
echo "========================================"

echo "Checking required CLI tools..."

for cmd in kubectl curl python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: $cmd is not installed."
        exit 1
    fi
done

WORK_DIR=$(mktemp -d)

trap 'rm -rf "$WORK_DIR"' EXIT

echo "Verifying DNS resolution..."

for host in dev qa app; do

    FQDN="$host.$DOMAIN"
    DNS_READY=false

    for attempt in {1..60}; do

        if python3 - "$FQDN" <<'PYTHON'
import socket
import sys

hostname = sys.argv[1]

try:
    addresses = socket.getaddrinfo(
        hostname,
        443,
        family=socket.AF_INET,
        type=socket.SOCK_STREAM
    )

    ips = sorted({item[4][0] for item in addresses})

    if not ips:
        raise SystemExit(1)

    print(f"DNS resolution: PASSED - {hostname}: {', '.join(ips)}")

except socket.gaierror as error:
    print(f"DNS resolution pending: {hostname}: {error}")
    raise SystemExit(1)
PYTHON
        then
            DNS_READY=true
            break
        fi

        echo "Waiting for DNS: $FQDN ($attempt/60)"
        sleep 10
    done

    if [[ "$DNS_READY" != "true" ]]; then
        echo "ERROR: DNS resolution failed for $FQDN"
        exit 1
    fi
done

echo "Verifying DEV and QA applications..."

for env in dev qa; do

    APP_NAME="my-web-app-$env"
    NAMESPACE="my-web-app-$env"
    FQDN="$env.$DOMAIN"

    echo "========================================"
    echo "Environment: $env"
    echo "Application: $APP_NAME"
    echo "URL: https://$FQDN"
    echo "========================================"

    echo "Checking Argo CD application status..."

    SYNC_STATUS=$(kubectl get applications.argoproj.io \
        "$APP_NAME" \
        -n "$ARGOCD_NAMESPACE" \
        --request-timeout=15s \
        -o jsonpath='{.status.sync.status}')

    HEALTH_STATUS=$(kubectl get applications.argoproj.io \
        "$APP_NAME" \
        -n "$ARGOCD_NAMESPACE" \
        --request-timeout=15s \
        -o jsonpath='{.status.health.status}')

    if [[ "$SYNC_STATUS" != "Synced" || \
          "$HEALTH_STATUS" != "Healthy" ]]; then

        echo "ERROR: Argo CD application is not ready."
        echo "Sync: $SYNC_STATUS"
        echo "Health: $HEALTH_STATUS"
        exit 1
    fi

    echo "Argo CD verification: PASSED"

    echo "Checking Kubernetes Deployment readiness..."

    kubectl rollout status \
        "deployment/$APP_NAME" \
        -n "$NAMESPACE" \
        --timeout=300s

    kubectl get pods -n "$NAMESPACE" -o wide

    echo "Verifying HTTP to HTTPS redirection..."

    REDIRECT_READY=false

    for attempt in {1..60}; do

        REDIRECT_RESULT=$(curl \
            --silent \
            --show-error \
            --connect-timeout 5 \
            --max-time 15 \
            --output /dev/null \
            --write-out '%{http_code} %{redirect_url}' \
            "http://$FQDN/" || true)

        case "$REDIRECT_RESULT" in
           "301 https://$FQDN/"|"301 https://$FQDN:443/"|\
           "302 https://$FQDN/"|"302 https://$FQDN:443/"|\
           "307 https://$FQDN/"|"307 https://$FQDN:443/"|\
           "308 https://$FQDN/"|"308 https://$FQDN:443/")
              REDIRECT_READY=true
              break
              ;;
        esac

        echo "Waiting for HTTPS redirect ($attempt/60)"
        sleep 10
    done

    if [[ "$REDIRECT_READY" != "true" ]]; then
        echo "ERROR: HTTP to HTTPS redirect failed."
        echo "Last response: $REDIRECT_RESULT"
        exit 1
    fi

    echo "HTTP to HTTPS redirect: PASSED"

    echo "Verifying HTTPS homepage..."

    HOMEPAGE_READY=false

    for attempt in {1..60}; do

        HTTP_CODE=$(curl \
            --silent \
            --show-error \
            --connect-timeout 5 \
            --max-time 15 \
            --output "$WORK_DIR/homepage.html" \
            --write-out '%{http_code}' \
            "https://$FQDN/") || HTTP_CODE="000"

        if [[ "$HTTP_CODE" == "200" ]]; then
            HOMEPAGE_READY=true
            break
        fi

        echo "Waiting for homepage: HTTP $HTTP_CODE ($attempt/60)"
        sleep 10
    done

    if [[ "$HOMEPAGE_READY" != "true" ]]; then
        echo "ERROR: HTTPS homepage verification failed."
        exit 1
    fi

    echo "HTTPS homepage and TLS verification: PASSED"

    echo "Verifying application health endpoint..."

    HEALTH_READY=false

    for attempt in {1..60}; do

        HTTP_CODE=$(curl \
            --silent \
            --show-error \
            --connect-timeout 5 \
            --max-time 15 \
            --output "$WORK_DIR/health.json" \
            --write-out '%{http_code}' \
            "https://$FQDN/health") || HTTP_CODE="000"

        if [[ "$HTTP_CODE" == "200" ]]; then

            if python3 - "$WORK_DIR/health.json" <<'PYTHON'
import json
import sys
from pathlib import Path

try:
    response = json.loads(Path(sys.argv[1]).read_text())

    if response.get("status") != "healthy":
        raise SystemExit("ERROR: Application is not healthy")

    print(f"Health response: {response}")
    print("Application health verification: PASSED")

except (ValueError, OSError, AttributeError) as error:
    print(f"Invalid health response: {error}")
    raise SystemExit(1)
PYTHON
            then
                HEALTH_READY=true
                break
            fi
        fi

        echo "Waiting for health endpoint ($attempt/60)"
        sleep 10
    done

    if [[ "$HEALTH_READY" != "true" ]]; then
        echo "ERROR: Application health verification failed."
        exit 1
    fi

    echo "$env application verification: PASSED"

done

echo "========================================"
echo "Application Verification Summary"
echo "========================================"

echo "DEV: PASSED"
echo "QA: PASSED"
echo "PROD DNS: PASSED"
echo "PROD application: Deferred until manual sync"

echo "========================================"
echo "Application Health Verification: PASSED"
echo "========================================"
