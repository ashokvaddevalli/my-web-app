# AWS EKS – End-to-End DevOps Project

## Project Overview

This project demonstrates an end-to-end DevOps implementation for a Python Flask application on Amazon EKS Auto Mode. Reusable Terraform modules provision infrastructure; GitHub Actions automates infrastructure, platform bootstrap, image builds, promotion and rollback. Helm packages the application, and Argo CD AppProject and ApplicationSet manage DEV, QA and PROD in separate namespaces on one cluster.

A shared internet-facing ALB routes requests by hostname, with Route 53 DNS and an ACM wildcard TLS certificate.

**Lab status (December 3, 2026):** Infrastructure destroyed and major regional chargeable resources verified absent. The URLs below are deployment targets, not currently live endpoints.

| Environment | URL | Desired replicas | Sync policy |
|---|---|---:|---|
| DEV | https://dev.ashokvaddevalli.xyz | 1 | Automatic, self-heal |
| QA | https://qa.ashokvaddevalli.xyz | 2 | Automatic, self-heal |
| PROD | https://app.ashokvaddevalli.xyz | 3 | Manual |

## Current Implementation Status

| Capability | Status |
|---|---|
| Terraform VPC, IAM, EKS and access automation | Apply and destroy tested; latest destroy removed 28 resources |
| Helm and multi-environment GitOps | Implemented; all three environments deployed and HTTPS health verified |
| Platform Bootstrap | Successful repeat execution in 2m 26s after redirect fix; clean corrected bootstrap retest pending |
| Application CI | Multi-architecture image build and DEV Git update tested |
| QA/PROD promotion | Git updates tested; new-image live promotion sequence skipped |
| Shared ALB, Route 53 and wildcard ACM | Verified before teardown |
| Git-based rollback | Earlier single-environment Git revert tested; dedicated rollback workflow failed on missing short tag; fix deferred |
| HPA, PDB, node scaling and maintenance | Previously tested; HPA/PDB disabled in latest Helm environments |
| Prometheus and Grafana | Previously tested; advanced observability deferred |
| Infrastructure cleanup | Completed; regional resource checks passed |

## Technologies Used

| Technology | Purpose |
|---|---|
| Python Flask | Web application development |
| Gunicorn | Python application server |
| Docker | Application containerization |
| Docker Hub | Container image registry |
| GitHub | Source code management |
| GitHub Actions | Infrastructure automation and application CI |
| Terraform | Infrastructure as code |
| Amazon S3 | Versioned remote Terraform state and native lockfile |
| Argo CD | GitOps continuous delivery |
| Helm | Reusable application packaging and Argo CD installation |
| Bash | Platform bootstrap and health verification |
| Prometheus and Grafana | Previously tested Kubernetes monitoring |
| AWS IAM and OIDC | Secure pipeline authentication |
| Amazon EKS Auto Mode | Kubernetes cluster and infrastructure management |
| Amazon EC2 | Kubernetes worker nodes |
| Amazon VPC | Cloud networking |
| Kubernetes | Container orchestration |
| Metrics Server | Resource metrics for HPA |
| AWS ALB | Application load balancing |
| Amazon Route 53 | DNS management |
| AWS ACM | SSL/TLS certificate management |
| GoDaddy | Domain registration |

## Application Architecture

```mermaid
flowchart TD
    User[Internet users] --> DNS[Route 53: dev, qa, app]
    DNS --> ALB[Shared ALB: HTTP redirect and ACM TLS]
    subgraph EKS[EKS Auto Mode - one cluster]
        DEV[DEV namespace: Ingress, Service, 1 pod]
        QA[QA namespace: Ingress, Service, 2 pods]
        PROD[PROD namespace: Ingress, Service, 3 pods]
        Argo[Argo CD AppProject and ApplicationSet]
        Argo -->|Auto sync| DEV
        Argo -->|Auto sync| QA
        Argo -->|Manual sync| PROD
    end
    ALB --> DEV
    ALB --> QA
    ALB --> PROD
```

The ALB uses IP targets to route traffic directly to pod IPs. All six application pods ran on two worker nodes during the final deployment test. The namespaces share infrastructure; they are not independent production security boundaries.

## CI/CD Pipeline Architecture

```mermaid
flowchart TD
    Git[GitHub main] --> TF[Terraform workflow]
    TF -->|OIDC| AWS[VPC, IAM, EKS]
    TF --> State[S3 remote state and lockfile]
    AWS --> Boot[Platform Bootstrap workflow]
    Boot --> Argo[Argo CD and platform configuration]
    Git --> CI[Build and Deploy to DEV]
    CI --> Hub[Docker Hub: short SHA and latest]
    CI --> Dev[DEV Helm values]
    Dev -->|Promote same tag| QA[QA Helm values]
    QA -->|Approval and promotion| Prod[PROD Helm values]
    Dev --> Argo
    QA --> Argo
    Prod --> Argo
    Hub -->|Image pull| EKS[Application workloads]
    Argo --> EKS
    Rollback[Rollback workflow] -->|Validated historical tag| Dev
```

The existing PNG diagrams in `docs/images/` describe the earlier single-environment architecture and have not been regenerated. The Mermaid diagrams above describe the latest design; the dedicated rollback path is implemented but not yet successfully exercised.

## Project Features

- Separate Terraform, Platform Bootstrap, application CI, promotion and rollback workflows.
- Reusable Helm chart with environment-specific values and shared ALB.
- AppProject restrictions and ApplicationSet-generated applications; PROD manual sync.
- DEV/QA automatic synchronization and self-healing; Git-based rollback design.
- Manual workflow execution using workflow_dispatch.
- Multi-architecture Docker image builds supporting AMD64 and ARM64.
- Docker image versioning using Git commit SHA and latest tags.
- Secure AWS authentication using OpenID Connect without long-lived AWS access keys.
- Previously tested Horizontal Pod Autoscaler (HPA) with 2–5 application replicas and a 50% CPU utilization target.
- Automatic worker node provisioning and consolidation using EKS Auto Mode.
- Multi-AZ pod distribution using topology spread constraints across zones and hostnames.
- Revision-aware pod distribution during rolling deployments.
- Previously tested Pod Disruption Budget (PDB) allowing a maximum of one unavailable replica during voluntary evictions.
- Validated planned worker node maintenance and automatic recovery.
- EKS Auto Mode infrastructure management.
- Kubernetes rolling deployments.
- CPU and memory requests and limits.
- Workflow concurrency control without cancelling active runs.
- Application readiness and liveness probes.
- Application Load Balancer integration using Kubernetes Ingress.
- ALB IP-based target registration.
- Custom domain configuration using Amazon Route 53.
- SSL/TLS termination using AWS Certificate Manager.
- HTTP-to-HTTPS redirection.
- Application health monitoring through the health endpoint.

## Repository Structure

```text
my-web-app/
├── .gitattributes
├── .github/
│   └── workflows/
│       ├── cicd.yml
│       ├── terraform.yml
│       ├── platform-bootstrap.yml
│       ├── promote.yml
│       └── rollback.yml
├── terraform/
│   ├── bootstrap/
│   ├── environments/dev/
│   ├── modules/
│   │   ├── vpc/
│   │   ├── iam/
│   │   └── eks/
│   └── github-oidc/
├── helm/my-web-app/
│   ├── Chart.yaml
│   ├── values.yaml
│   ├── values-dev.yaml
│   ├── values-qa.yaml
│   ├── values-prod.yaml
│   └── templates/
├── argocd/
│   ├── application.yaml (legacy)
│   ├── appproject.yaml
│   └── applicationset.yaml
├── platform/
│   ├── argocd/values.yaml
│   ├── namespaces/namespaces.yaml
│   └── scripts/
│       ├── verify-eks.sh
│       ├── install-argocd.sh
│       ├── configure-platform.sh
│       ├── configure-dns.sh
│       └── verify-applications.sh
├── monitoring/
│   └── prometheus/
│       └── values.yaml
├── k8s/
│   ├── namespace.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── ingressclass.yaml
│   ├── ingressclassparams.yaml
│   ├── hpa.yaml
│   └── pdb.yaml
├── docs/
│   └── images/
│       ├── application-architecture.png
│       └── cicd-pipeline.png
├── .dockerignore
├── .gitignore
├── app.py
├── Dockerfile
├── requirements.txt
└── README.md
```

## AWS Infrastructure

| Resource | Configuration |
|---|---|
| AWS Region | us-east-1 |
| EKS Cluster | my-web-app-eks |
| Cluster Mode | EKS Auto Mode |
| Kubernetes Namespaces | my-web-app-dev, my-web-app-qa, my-web-app-prod |
| Application Replicas | DEV 1, QA 2, PROD 3; 2–5 previously tested with HPA |
| HPA CPU Target | 50% (deferred) |
| NodePools | system, general-purpose |
| Current VPC Availability Zones | us-east-1a and us-east-1b |
| VPC CIDR | 10.0.0.0/16 |
| Public subnets | 10.0.1.0/24, 10.0.2.0/24 |
| Private subnets | 10.0.11.0/24, 10.0.12.0/24 (isolated, no NAT) |
| Pod Disruption Budget | maxUnavailable: 1 (deferred) |
| Load Balancer | One shared Application Load Balancer |
| Load Balancer Scheme | Internet-facing |
| Target Type | IP |
| Ingress Class | alb |
| Kubernetes Service | ClusterIP |
| Application Port | 5000 |
| HTTP Listener | 80 |
| HTTPS Listener | 443 |
| DNS Provider | Amazon Route 53 |
| Certificate Provider | AWS Certificate Manager |

## Terraform Infrastructure Automation

Terraform uses reusable VPC, IAM and EKS modules under `terraform/modules/`, with the dev root configuration in `terraform/environments/dev/`.

- VPC with two public and two isolated private subnets, Internet Gateway, route tables and load balancer subnet tags.
- EKS Auto Mode with built-in `general-purpose` and `system` NodePools; cluster uses public subnets for this cost-conscious lab.
- Separate cluster and node IAM roles, API authentication and explicit EKS access entries.
- S3 backend with versioning, encryption, public access blocking and `use_lockfile = true`; bootstrap bucket is managed separately.
- GitHub Actions assumes a dedicated Terraform IAM role via OIDC; no permanent AWS access keys.

The infrastructure workflow `.github/workflows/terraform.yml` supports manual `plan`, `apply` and `destroy`. Apply requires `APPLY`; destroy requires `DESTROY`. It checks formatting, initializes and validates Terraform, creates a saved plan and applies that plan in the same run. Confirmation is not an independent approval gate.

An earlier full destroy of 26 managed resources and subsequent recreation were tested. The latest configuration adds two bootstrap-role EKS access resources, bringing the total to 28. The latest apply and destroy succeeded. The recreation initially encountered an IAM PassRole error, resolved by allowing the node role to be passed to the required EKS/EC2 services. The final cluster became active and application workloads were successfully deployed before teardown.

## Platform Bootstrap Automation

The manually triggered `.github/workflows/platform-bootstrap.yml` workflow runs on main, uses a dedicated OIDC role, shares the infrastructure concurrency group and has a 180-minute job timeout. It installs a compatible kubectl and pinned Helm version (v4.3.2 in the lab), validates Bash syntax and runs five scripts in order:

| Script | Responsibility |
|---|---|
| `verify-eks.sh` | Verify cluster readiness, kubeconfig and Kubernetes permissions |
| `install-argocd.sh` | Helm upgrade/install Argo CD; wait for CRDs and component rollouts |
| `configure-platform.sh` | Apply namespaces, IngressClassParams, IngressClass, AppProject and ApplicationSet; verify sync policies and DEV/QA readiness |
| `configure-dns.sh` | Discover shared ALB, UPSERT three Route 53 A aliases, wait for INSYNC and verify records |
| `verify-applications.sh` | Verify DNS, rollouts, HTTPS redirects, TLS, homepages and JSON health responses; defer PROD workload checks |

Scripts use strict Bash mode, bounded waits and LF line endings. The workflow refreshes AWS credentials between major phases and collects diagnostics on failure. Helm upgrade/install, kubectl apply and Route 53 UPSERT support repeat execution.

The first live run failed after 14m 41s because the ALB returned `https://dev.ashokvaddevalli.xyz:443/` rather than the exact expected URL without the port. Commit `89ba546` corrected validation to accept both forms while retaining HTTPS and hostname checks. Local verification passed; the subsequent complete workflow passed in 2m 26s, including health verification in 9s. This validates repeat execution, not a clean installation of the corrected workflow from scratch.

## GitHub Actions Application CI Workflow

`.github/workflows/cicd.yml` (**Build and Deploy to DEV**) runs manually on main, builds AMD64 and ARM64 images with QEMU/Buildx, publishes `latest` and a 12-character Git SHA tag to Docker Hub, and commits the tag to `helm/my-web-app/values-dev.yaml`. Argo CD handles deployment; CI does not authenticate to AWS or execute kubectl.

### Promotion and rollback

- `promote.yml` promotes the same image tag DEV → QA → PROD, checks the source tag and registry manifest, validates Helm lint/render output and commits the target values file. GitHub environments are used for approval configuration, with PROD intended to require review. PROD also requires manual Argo CD sync.
- `rollback.yml` validates the requested environment and 12-character tag, checks the registry, updates the target values file and validates Helm before committing.
- Image `d10cac3afced` was built and promoted in Git to all three environments; all three were deployed and healthy. A new-image live promotion sequence was skipped.
- The dedicated DEV rollback attempt to `7e1206dee707` failed at registry validation. The historical image was published as `7e1206dee707b326da1d433343924a4f163bd705`. No Git changes were committed. Supporting both full and short SHA tags or adding a verified short alias is deferred. The earlier Git-revert rollback test remains valid historical evidence.

Short SHA tags are convenient but mutable unless registry protections are enforced. Production should prefer immutable digests, protected branches and independent approvals. Git promotion success alone does not prove a successful live deployment.

### GitHub Secrets and Variables

| Name | Type | Purpose |
|---|---|---|
| DOCKERHUB_USERNAME | Secret | Docker Hub username |
| DOCKERHUB_TOKEN | Secret | Docker Hub token |
| AWS_ROLE_ARN | Secret | Legacy direct deployment role; unused by current CI |
| TERRAFORM_AWS_ROLE_ARN | Variable | Infrastructure OIDC role |
| PLATFORM_BOOTSTRAP_AWS_ROLE_ARN | Variable | Platform bootstrap OIDC role |
| AWS_REGION | Variable | us-east-1 |
| TF_VERSION | Variable | Terraform version (lab: 1.17.2) |

## Argo CD GitOps

Argo CD v3.6.4 was installed via Helm chart 10.20.4 in `argocd`, using a non-HA lab configuration with ClusterIP access. Application controller, repository server, server, Redis and ApplicationSet controller are enabled; Dex and notifications are disabled.

| Setting | Value |
|---|---|
| Project | my-web-app-project |
| ApplicationSet | my-web-app-appset |
| Applications | my-web-app-dev, my-web-app-qa, my-web-app-prod |
| Repository | https://github.com/ashokvaddevalli/my-web-app.git |
| Revision / path | main / helm/my-web-app |
| Values | values-dev.yaml, values-qa.yaml, values-prod.yaml |
| Destination | In-cluster API; environment-specific namespace |
| DEV/QA | Auto-sync and self-heal enabled |
| PROD | Manual sync; self-heal disabled |
| Prune | Disabled |
| Preserve resources on ApplicationSet deletion | Enabled |

The AppProject restricts source repositories, destinations and permitted namespaced resource kinds. Namespaces and cluster-scoped ingress configuration are applied separately. Legacy `argocd/application.yaml` and plain Kubernetes manifests are retained for reference; do not apply entire legacy directories alongside the Helm deployment.

### GitOps validation

Earlier single-environment tests verified automated image deployment, self-healing (manual scale from two to one, restored to two), and Git revert (`dc89627` reverted by `8612b63`) with healthy HTTPS. Latest multi-environment tests verified DEV/QA Synced and Healthy, successful bootstrap rerun, and manual PROD deployment with three Ready pods and HTTP 200. Dedicated rollback and new-image live promotion remain incomplete.

```bash
kubectl get applications -n argocd
kubectl get applicationsets -n argocd
kubectl get application my-web-app-prod -n argocd -o jsonpath='{.spec.syncPolicy.automated.enabled}'; echo
```

## Kubernetes Deployment

The application is deployed using the following Kubernetes resources:

| Resource | Purpose |
|---|---|
| Namespace | Logical isolation of application resources |
| Deployment | Application replica and rolling update management |
| Service | Application service discovery and port configuration |
| Ingress | External HTTP/HTTPS routing |
| IngressClass | EKS Auto Mode ALB controller configuration |
| IngressClassParams | ALB infrastructure and certificate configuration |
| HorizontalPodAutoscaler | CPU-based scaling (retained manifest, excluded currently) |
| PodDisruptionBudget | Limits voluntary pod evictions (retained manifest, excluded currently) |

### Container resource configuration

| Environment | CPU request / limit | Memory request / limit |
|---|---|---|
| DEV | 100m / 250m | 128Mi / 256Mi |
| QA | 100m / 500m | 128Mi / 512Mi |
| PROD | 200m / 1000m | 256Mi / 512Mi |

The container uses Python 3.12 slim and Gunicorn on port 5000. Both Kubernetes probes use `/health`.

## Autoscaling and High Availability

The following HPA, PDB and maintenance results are from the earlier cluster. The latest Helm deployment specifies 1/2/3 replicas for DEV/QA/PROD, enables topology spread for QA/PROD and disables HPA/PDB in all three environments. Historical node counts and Availability Zones below do not describe the recreated cluster.

### Horizontal Pod Autoscaler (HPA)

The `k8s/hpa.yaml` manifest targets the application Deployment using CPU metrics from Metrics Server. During that test, the Deployment did not specify a fixed replica count because HPA managed it.

| Setting | Value |
|---|---|
| Minimum replicas | 2 |
| Maximum replicas | 5 |
| Target average CPU utilization | 50% of requested CPU |

A temporary BusyBox load generator sent repeated HTTP requests to the internal service. CPU utilization reached 143%, and HPA scaled from 2 to 4 and then 5 replicas. After removing the load generator, the application returned to 2 replicas.

```bash
kubectl get hpa -n my-web-app
kubectl top pods -n my-web-app
kubectl top nodes
```

### Automatic Worker Node Scaling

EKS Auto Mode manages worker node provisioning and consolidation through its built-in NodePools. No separately installed Karpenter or Cluster Autoscaler is required for this lab.

A temporary test pod requesting 1700m CPU and 512Mi memory was scheduled on a newly provisioned general-purpose node. The cluster scaled from 3 to 4 nodes and returned to 3 after the test pod was deleted. This test was performed before enabling multi-AZ application placement.

```bash
kubectl get nodepools
kubectl get nodeclaims
kubectl get nodes -L topology.kubernetes.io/zone,karpenter.sh/nodepool
```

### Multi-AZ Pod Distribution

Application pods target the `general-purpose` NodePool. The Deployment uses two topology spread constraints:

| Setting | Configuration |
|---|---|
| Topology keys | `topology.kubernetes.io/zone`, `kubernetes.io/hostname` |
| maxSkew | 1 |
| minDomains | 2 |
| whenUnsatisfiable | DoNotSchedule |
| Label selector | app: my-web-app |
| matchLabelKeys | pod-template-hash |

The revision-aware selector helps distribute pods belonging to the same Deployment revision during rolling updates. A subsequent deployment successfully placed both application pods on separate worker nodes in us-east-1b and us-east-1d without manual pod deletion. Strict scheduling constraints can leave pods Pending when eligible capacity is unavailable.

```bash
kubectl get pods -n my-web-app -o wide
kubectl get nodes -L topology.kubernetes.io/zone,karpenter.sh/nodepool
```

### Pod Disruption Budget (PDB)

The `k8s/pdb.yaml` manifest limits voluntary disruptions to the application:

```yaml
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: my-web-app-pdb
  namespace: my-web-app
spec:
  maxUnavailable: 1
  selector:
    matchLabels:
      app: my-web-app
```

With two healthy replicas, one voluntary eviction is allowed. With five healthy replicas, the budget requires four to remain healthy. PDB does not prevent unexpected node failures, direct pod deletion, Deployment rolling updates or forced termination.

```bash
kubectl get pdb -n my-web-app
kubectl describe pdb my-web-app-pdb -n my-web-app
```

## Planned Worker Node Maintenance Test

A general-purpose worker node hosting one application pod was cordoned and drained using the Kubernetes Eviction API. The other application pod remained running in a different Availability Zone.

For a controlled lab test only, first verify the selected node, its workloads, the PDB and application health. Drain only one application node at a time:

```bash
kubectl drain <general-purpose-node-name> --ignore-daemonsets --timeout=5m
```

| Validation | Observed result |
|---|---|
| Pod eviction and node drain | Successful |
| Replacement worker node | Automatically provisioned |
| Replacement container startup | 26 seconds from replacement pod creation |
| Final application replicas | 2/2 Ready |
| Final application placement | us-east-1b and us-east-1d |
| Kubernetes node count | 4 → 5 → 4 |
| PDB allowed disruptions after recovery | 1 |
| HTTPS after recovery | HTTP 200 |

The old drained node was removed from Kubernetes. Its final EC2 termination state was not separately verified. Continuous HTTP results were not recorded in the test evidence, so zero downtime is not claimed. The test demonstrated an allowed eviction, not rejection of a second eviction. Unexpected EC2 failure testing was skipped because the instances are EKS-managed and direct EC2 lifecycle operations are restricted.

### EKS Auto Mode Managed Instance Visibility

In this account, managed EC2 instances are hidden by default. They remain running and billable. Use read-only AWS CLI commands to inspect them:

```bash
aws ec2 get-managed-resource-visibility --region us-east-1
aws ec2 describe-instances --region us-east-1 \
  --include-managed-resources \
  --filters Name=instance-state-name,Values=running \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType,State.Name,Placement.AvailabilityZone]' \
  --output table
```

The instance Operator metadata confirmed `Managed: true`, `Principal: eks.amazonaws.com` and `HiddenByDefault: true` for an application worker node.

## DNS and SSL/TLS Configuration

The custom domain is registered through GoDaddy, with DNS management delegated to Amazon Route 53.

Three A Alias records (dev, qa, app) point to the shared AWS Application Load Balancer. Bootstrap updates these records after recreation.

AWS Certificate Manager provides a DNS-validated wildcard certificate for `*.ashokvaddevalli.xyz`. It covers the three first-level subdomains, not the apex or nested subdomains.

### Traffic Configuration

| Traffic | Configuration |
|---|---|
| HTTP | Port 80 – redirects to HTTPS |
| HTTPS | Port 443 – secure application access |
| Backend traffic | HTTP on port 5000 |
| TLS termination | Application Load Balancer |

The ACM certificate is managed at the load balancer level. No SSL/TLS certificate installation is required inside the application containers.

## Application Endpoints

| Endpoint | Method | Description |
|---|---|---|
| / | GET | Application home page |
| /welcome | POST | Personalized welcome page |
| /health | GET | Application health check |

## Deployment Instructions

Prerequisites: AWS account, AWS CLI, Terraform, kubectl, Docker Hub repository, separately bootstrapped S3 backend, GitHub OIDC provider and Terraform/bootstrap IAM roles, GitHub secrets/variables, Route 53 hosted zone and issued wildcard ACM certificate. Adapt account-specific configuration before reuse. Ensure all environment image tags exist in the registry.

1. Run **Terraform Infrastructure CI/CD** on main with `plan`, then `apply` and confirmation `APPLY`.
2. Verify EKS is ACTIVE and configure local access:

```bash
aws eks update-kubeconfig --region us-east-1 --name my-web-app-eks
kubectl get nodes
aws eks list-access-entries --cluster-name my-web-app-eks --region us-east-1
```

Zero nodes before workloads are scheduled can be normal for Auto Mode.

3. Run **Platform Bootstrap** on main. Verify the successful workflow summary and DEV/QA health.
4. Access Argo CD locally:

```bash
kubectl port-forward svc/argocd-server -n argocd 9090:443
```

Open `https://localhost:9090`. In a separate terminal retrieve the initial password privately (username `admin`):

```bash
kubectl get secret argocd-initial-admin-secret -n argocd -o jsonpath='{.data.password}' | base64 -d; echo
```

Rotate the initial password; never commit or share it. The local UI uses a self-signed certificate in this lab.

5. Review PROD desired state and manually synchronize `my-web-app-prod` with prune and force disabled. Verify rollout and HTTPS health.
6. For subsequent releases, run **Build and Deploy to DEV**, verify DEV, promote to QA, verify QA, then promote to PROD with approval and manually sync. This full new-image live sequence remains to be retested.

## Application Verification

Run only while infrastructure exists:

```bash
kubectl get nodes -o wide
kubectl get applications -n argocd
for env in dev qa prod; do
  kubectl get pods,svc,ingress -n "my-web-app-$env"
  kubectl rollout status deployment/my-web-app-$env -n "my-web-app-$env"
  kubectl get deployment my-web-app-$env -n "my-web-app-$env" -o jsonpath='{.spec.template.spec.containers[*].image}'; echo
done
bash platform/scripts/verify-applications.sh
curl -i https://app.ashokvaddevalli.xyz/health
curl -I http://app.ashokvaddevalli.xyz/
```

The script validates DEV/QA application health and PROD DNS; check PROD separately after manual sync. Expected health response is HTTP 200 with `{"status":"healthy"}`. A valid HTTP redirect may include explicit port `:443`.

### Latest observed results (before teardown)

| Environment | Ready pods | Image tag | HTTPS health |
|---|---:|---|---|
| DEV | 1/1 | d10cac3afced | 200 OK |
| QA | 2/2 | d10cac3afced | 200 OK |
| PROD | 3/3 | d10cac3afced | 200 OK |

All six application pods had zero restarts in the observed outputs. DEV/QA Argo CD sync and health were verified; PROD final Argo CD status was not separately captured after manual sync.

## Monitoring (Previously Tested)

Prometheus and Grafana were installed using the `kube-prometheus-stack` Helm chart with lab values in `monitoring/prometheus/values.yaml`. Cluster, node, namespace and pod dashboards were verified. A CPU load test demonstrated HPA scaling from two to five replicas and back to two. Grafana was accessed through port forwarding. Monitoring was removed during earlier infrastructure cleanup and was not installed in the latest cluster. Loki/Alloy, custom alert delivery and dashboard export were not completed.

## Troubleshooting and Lessons Learned

| Issue | Resolution / lesson |
|---|---|
| ImagePullBackOff | Correct image repository and tag |
| ARM64/AMD64 mismatch | Multi-platform Docker Buildx images |
| Load balancer pending | Public subnet discovery tags |
| OIDC failure after repository rename | Restore matching repository identity or update trust policy |
| Terraform state persistence failure | Recover errored state after checking resources and lock ownership; avoid blind reapply |
| EKS IAM PassRole denial | Correct node-role pass permissions |
| Windows port 8080 binding failure | Use local port 9090 for Argo CD |
| Argo CD initial OutOfSync | Review diff and adopt existing resources with tracking metadata |
| Git revision mismatch | Allow Git polling to detect the new commit |
| Manual replica drift | Auto-sync with self-healing restored desired replicas |
| Helm image validation failed | Match quoted rendered image value |
| Docker Hub TLS handshake timeout | Retry succeeded for QA promotion; automated retry deferred |
| ALB redirect included :443 | Accept explicit default HTTPS port; fix verified |
| Rollback short tag missing | Registry validation blocked update; full-SHA support deferred |

## Security Implementation

- AWS IAM role-based authentication.
- GitHub Actions OIDC integration.
- No hardcoded AWS credentials.
- GitHub Secrets for sensitive configuration.
- HTTPS-secured public application access.
- AWS-managed SSL/TLS certificate.
- TLS 1.2 and TLS 1.3 security policy.
- Kubernetes namespace-based organization (not a standalone security boundary).
- ClusterIP service for internal application service configuration.
- Application health checks and Kubernetes probes.

## Future Enhancements

- [x] Configure Kubernetes CPU and memory requests and limits.
- [x] Verify CPU utilization and HPA behavior under load.
- [x] Implement Horizontal Pod Autoscaler (HPA).
- [x] Test automatic worker node scaling.
- [x] Implement Multi-AZ pod distribution and revision-aware topology spread constraints.
- [x] Implement Pod Disruption Budget (PDB).
- [x] Test planned worker node maintenance and automatic recovery.
- [x] Configure Prometheus for metrics collection (previous lab).
- [x] Configure Grafana dashboards (previous lab).
- [ ] Implement centralized logging using Loki and Grafana Alloy.
- [x] Implement Argo CD for GitOps-based deployments and self-healing.
- [x] Provision, destroy and recreate AWS infrastructure using Terraform and GitHub Actions.
- [ ] Integrate SonarQube for code quality analysis.
- [ ] Integrate Trivy for container vulnerability scanning.
- [ ] Implement AWS WAF (optional).
- [x] Test Git-based rollback.
- [ ] Test Argo CD dashboard rollback and pruning.
- [x] Save declarative AppProject/ApplicationSet and automate Argo CD installation.
- [x] Implement reusable Helm chart and multi-environment Platform Bootstrap.
- [x] Deploy DEV, QA and PROD with shared ALB and wildcard TLS.
- [x] Implement promotion and rollback workflows.
- [ ] Retest full live promotion and fix/test historical-tag rollback.
- [ ] Retest corrected bootstrap on a freshly created cluster.
- [ ] Rancher evaluation (skipped for this phase).
- [ ] Restore HPA/PDB and monitoring when needed.
- [ ] Configure monitoring alerts.
- [ ] Implement AWS cost monitoring and optimization.

## Cost Management

This project uses AWS resources that may incur charges, including Amazon EKS, EC2 worker nodes, Application Load Balancer, public IPv4 addresses and Route 53 hosted zones.

Multi-AZ placement requires additional worker capacity compared with single-node placement. PDB and strict topology constraints can also limit consolidation. Resources should be reviewed regularly and removed when they are no longer required. EKS control plane charges continue even when application replicas are scaled to zero. The demo URL may be unavailable when lab infrastructure is removed.

### Cleanup and recreation

Stop GitOps reconciliation before removing Ingress resources, so self-healing cannot recreate the ALB. Preserve Git source and the separately managed backend.

```bash
kubectl delete applicationset my-web-app-appset -n argocd --cascade=orphan
kubectl delete applications.argoproj.io my-web-app-dev my-web-app-qa my-web-app-prod -n argocd
for env in dev qa prod; do
  kubectl delete ingress my-web-app-$env-ingress -n my-web-app-$env
done
aws elbv2 describe-load-balancers --region us-east-1 --query 'LoadBalancers[].LoadBalancerName' --output json
aws elbv2 describe-target-groups --region us-east-1 --query 'TargetGroups[].TargetGroupName' --output json
```

Wait for project ALB and target groups to disappear. Run **Terraform Infrastructure CI/CD** with `destroy` and confirmation `DESTROY`. No separate Argo CD uninstall or pod deletion is required. Verify remaining resources:

```bash
aws eks list-clusters --region us-east-1
aws ec2 describe-instances --region us-east-1 --include-managed-resources --filters 'Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down' --query 'Reservations[].Instances[].InstanceId' --output json
aws ec2 describe-volumes --region us-east-1 --include-managed-resources --query 'Volumes[].VolumeId' --output json
aws elbv2 describe-load-balancers --region us-east-1 --query 'LoadBalancers[].LoadBalancerName' --output json
aws ec2 describe-addresses --region us-east-1 --query 'Addresses[].PublicIp' --output json
aws ec2 describe-nat-gateways --region us-east-1 --filter 'Name=state,Values=pending,available,deleting' --query 'NatGateways[].NatGatewayId' --output json
aws ec2 describe-vpcs --region us-east-1 --query 'Vpcs[].{ID:VpcId,CIDR:CidrBlock,Default:IsDefault}' --output table
```

### Final cleanup evidence — December 3, 2026

- Terraform Destroy succeeded in 4m 51s: 0 added, 0 changed, 28 destroyed.
- EKS clusters, active/stopped EC2 instances (including managed nodes), EBS volumes, ALBs, target groups, Elastic IPs and active NAT gateways returned empty results in us-east-1.
- Project VPC deleted; one VPC with CIDR 172.31.0.0/16 remains, apparently the default VPC (IsDefault not yet verified).
- S3 state, IAM/OIDC, Route 53 hosted zone, ACM certificate and Docker images retained. DNS aliases may still reference the deleted ALB until the next bootstrap.
- Estimated retained AWS cost: approximately $0.50–$1/month for hosted zone and small S3 storage, subject to usage. Previously accrued charges remain payable. Other regions, snapshots and unrelated services were not audited; check AWS Billing for actual charges.

The lab can be recreated using Terraform Apply followed by Platform Bootstrap and manual PROD sync. No live application endpoint is promised while infrastructure is destroyed.

## Project Objective

The objective of this project is to demonstrate practical experience in cloud infrastructure, container orchestration, CI/CD automation, Kubernetes networking, secure cloud deployments, DNS management, autoscaling, high availability, planned infrastructure maintenance and modern DevOps practices, infrastructure as code and GitOps continuous delivery.

## Author

**Ashok Vaddevalli**

DevOps | Cloud Engineering | Kubernetes | CI/CD | Infrastructure Automation

- GitHub: https://github.com/ashokvaddevalli
- LinkedIn: https://www.linkedin.com/in/ashokvaddevalli/
