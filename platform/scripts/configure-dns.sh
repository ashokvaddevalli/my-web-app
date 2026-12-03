#!/usr/bin/env bash

set -euo pipefail

export AWS_PAGER=""

AWS_REGION="${AWS_REGION:-us-east-1}"
EKS_CLUSTER_NAME="${EKS_CLUSTER_NAME:-my-web-app-eks}"
HOSTED_ZONE_ID="Z018739232H12T1NH2O5X"
DOMAIN="ashokvaddevalli.xyz"

echo "========================================"
echo "Route53 DNS Configuration"
echo "========================================"

echo "Checking required CLI tools..."

for cmd in aws kubectl python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: $cmd is not installed."
        exit 1
    fi
done

echo "Waiting for shared ALB hostname..."

ALB_FOUND=false

for attempt in {1..90}; do

    DEV_ALB=$(kubectl get ingress \
        my-web-app-dev-ingress \
        -n my-web-app-dev \
        --request-timeout=10s \
        -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' \
        2>/dev/null || true)

    QA_ALB=$(kubectl get ingress \
        my-web-app-qa-ingress \
        -n my-web-app-qa \
        --request-timeout=10s \
        -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' \
        2>/dev/null || true)

    echo "Attempt $attempt/90"
    echo "DEV ALB: $DEV_ALB"
    echo "QA ALB: $QA_ALB"

    if [[ -n "$DEV_ALB" && "$DEV_ALB" == "$QA_ALB" ]]; then
        ALB_FOUND=true
        ALB_DNS="${DEV_ALB%.}"
        break
    fi

    sleep 10
done

if [[ "$ALB_FOUND" != "true" ]]; then
    echo "ERROR: Shared ALB hostname not available."
    exit 1
fi

echo "Shared ALB DNS: $ALB_DNS"

echo "Retrieving EKS cluster VPC ID..."

VPC_ID=$(aws eks describe-cluster \
    --name "$EKS_CLUSTER_NAME" \
    --region "$AWS_REGION" \
    --query 'cluster.resourcesVpcConfig.vpcId' \
    --output text)

if [[ -z "$VPC_ID" || "$VPC_ID" == "None" ]]; then
    echo "ERROR: EKS VPC ID not found."
    exit 1
fi

echo "EKS VPC ID: $VPC_ID"

echo "Discovering matching active ALB..."

ALB_ZONE_ID=""

for attempt in {1..60}; do

    ALB_ZONE_ID=$(aws elbv2 describe-load-balancers \
        --region "$AWS_REGION" \
        --query "LoadBalancers[?DNSName=='${ALB_DNS}' && VpcId=='${VPC_ID}' && Type=='application' && Scheme=='internet-facing' && State.Code=='active'].CanonicalHostedZoneId | [0]" \
        --output text)

    if [[ -n "$ALB_ZONE_ID" && "$ALB_ZONE_ID" != "None" ]]; then
        break
    fi

    echo "Waiting for active ALB ($attempt/60)"
    sleep 10
done

if [[ -z "$ALB_ZONE_ID" || "$ALB_ZONE_ID" == "None" ]]; then
    echo "ERROR: Matching active ALB not found."
    exit 1
fi

echo "ALB canonical hosted zone: $ALB_ZONE_ID"

echo "Generating Route53 change batch..."

WORK_DIR=$(mktemp -d)

trap 'rm -rf "$WORK_DIR"' EXIT

CHANGE_FILE="$WORK_DIR/route53-changes.json"
RECORDS_FILE="$WORK_DIR/route53-records.json"

ALIAS_DNS="dualstack.${ALB_DNS#dualstack.}."

export DOMAIN ALIAS_DNS ALB_ZONE_ID CHANGE_FILE

python3 - <<'PYTHON'
import json
import os
from pathlib import Path

domain = os.environ["DOMAIN"]
alias_dns = os.environ["ALIAS_DNS"]
alb_zone_id = os.environ["ALB_ZONE_ID"]

changes = []

for host in ["dev", "qa", "app"]:
    changes.append({
        "Action": "UPSERT",
        "ResourceRecordSet": {
            "Name": f"{host}.{domain}.",
            "Type": "A",
            "AliasTarget": {
                "HostedZoneId": alb_zone_id,
                "DNSName": alias_dns,
                "EvaluateTargetHealth": False
            }
        }
    })

batch = {
    "Comment": "Configure shared ALB application DNS records",
    "Changes": changes
}

Path(os.environ["CHANGE_FILE"]).write_text(
    json.dumps(batch, indent=2) + "\n"
)

print(json.dumps(batch, indent=2))
PYTHON

echo "Updating Route53 alias records..."

CHANGE_ID=$(aws route53 change-resource-record-sets \
    --hosted-zone-id "$HOSTED_ZONE_ID" \
    --change-batch "file://$CHANGE_FILE" \
    --query 'ChangeInfo.Id' \
    --output text)

echo "Route53 change ID: $CHANGE_ID"

echo "Waiting for Route53 change to become INSYNC..."

aws route53 wait resource-record-sets-changed \
    --id "$CHANGE_ID"

echo "Retrieving updated DNS records..."

aws route53 list-resource-record-sets \
    --hosted-zone-id "$HOSTED_ZONE_ID" \
    --output json > "$RECORDS_FILE"

export RECORDS_FILE

python3 - <<'PYTHON'
import json
import os
from pathlib import Path

records = json.loads(
    Path(os.environ["RECORDS_FILE"]).read_text()
)["ResourceRecordSets"]

domain = os.environ["DOMAIN"]
expected_dns = os.environ["ALIAS_DNS"].rstrip(".").lower()
expected_zone = os.environ["ALB_ZONE_ID"]

for host in ["dev", "qa", "app"]:
    name = f"{host}.{domain}."

    matches = [
        record for record in records
        if record["Name"] == name
        and record["Type"] == "A"
    ]

    if len(matches) != 1:
        raise SystemExit(f"ERROR: Unexpected DNS records for {name}")

    alias = matches[0].get("AliasTarget", {})

    if alias.get("DNSName", "").rstrip(".").lower() != expected_dns:
        raise SystemExit(f"ERROR: Alias DNS mismatch for {name}")

    if alias.get("HostedZoneId") != expected_zone:
        raise SystemExit(f"ERROR: Alias hosted zone mismatch for {name}")

    if alias.get("EvaluateTargetHealth") is not False:
        raise SystemExit(f"ERROR: Target health setting mismatch for {name}")

    print(f"DNS verification: PASSED - {name}")

print("All application DNS records verified.")
PYTHON

echo "========================================"
echo "Route53 DNS Configuration: PASSED"
echo "========================================"
