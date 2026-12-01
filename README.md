# AWS EKS – End-to-End DevOps Project

## Project Overview

This project demonstrates an end-to-end DevOps implementation for a Python Flask web application deployed on Amazon Elastic Kubernetes Service (EKS) using EKS Auto Mode.

AWS infrastructure is provisioned using reusable Terraform modules and a GitHub Actions infrastructure workflow. The application is containerized using Docker, published to Docker Hub, and deployed through Argo CD GitOps. GitHub Actions builds the image and commits its SHA tag to Git; Argo CD reconciles Kubernetes with that desired state.

The application is exposed through an AWS Application Load Balancer (ALB) with a custom domain managed by Amazon Route 53 and secured using an AWS Certificate Manager (ACM) SSL/TLS certificate.

**Application URL:** https://app.ashokvaddevalli.xyz

## Current Implementation Status

| Capability | Status |
|---|---|
| Terraform VPC, IAM and EKS automation | Implemented; create, destroy and recreate tested |
| GitHub Actions application CI and Argo CD CD | Implemented and tested |
| ALB, Route 53, ACM and HTTPS | Working at last verification |
| Fixed replicas and multi-AZ topology constraints | Active; two pods on separate nodes/subnets verified |
| Argo CD auto-sync and self-healing | Active and tested |
| Git-based rollback | Tested successfully |
| HPA, PDB and planned node maintenance | Previously tested; HPA/PDB deferred in current deployment |
| Prometheus and Grafana | Previously installed and tested; not currently deployed |
| Dashboard rollback, automatic pruning, Rancher, Loki and alerting | Skipped or deferred |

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

![AWS EKS application architecture](docs/images/application-architecture.png)

The ALB uses IP target mode to forward application traffic directly to Kubernetes pod IP addresses. Kubernetes Ingress and Service resources define the routing configuration.

## CI/CD Pipeline Architecture

![GitHub Actions CI/CD pipeline](docs/images/cicd-pipeline.png)

The existing PNG diagrams illustrate the original architecture and have not been regenerated. The following diagram represents the current GitOps implementation.

```mermaid
flowchart TD
    Git[GitHub repository] --> Infra[Terraform GitHub Actions workflow]
    Infra -->|OIDC| AWS[VPC, IAM, EKS Auto Mode]
    Infra --> State[S3 remote state and lockfile]
    Git --> CI[Application GitHub Actions workflow]
    CI --> Hub[Docker Hub SHA-tagged image]
    CI -->|Commit image tag| Git
    Git --> Argo[Argo CD auto-sync and self-heal]
    Argo --> EKS[Kubernetes Deployment]
    AWS --> EKS
    Hub -->|Image pull| EKS
    User[User] --> DNS[Route 53]
    DNS --> ALB[ALB with ACM TLS]
    ALB --> EKS
```

## Project Features

- Separate Terraform infrastructure automation and GitOps application delivery workflows.
- Argo CD automatic synchronization, self-healing and Git-based rollback.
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
├── .github/
│   └── workflows/
│       ├── cicd.yml
│       └── terraform.yml
├── terraform/
│   ├── bootstrap/
│   ├── environments/dev/
│   ├── modules/
│   │   ├── vpc/
│   │   ├── iam/
│   │   └── eks/
│   └── github-oidc/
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
| Kubernetes Namespace | my-web-app |
| Application Replicas | 2 fixed (current); 2–5 previously tested with HPA |
| HPA CPU Target | 50% (deferred) |
| NodePools | system, general-purpose |
| Current VPC Availability Zones | us-east-1a and us-east-1b |
| VPC CIDR | 10.0.0.0/16 |
| Public subnets | 10.0.1.0/24, 10.0.2.0/24 |
| Private subnets | 10.0.11.0/24, 10.0.12.0/24 (isolated, no NAT) |
| Pod Disruption Budget | maxUnavailable: 1 (deferred) |
| Load Balancer | Application Load Balancer |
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

A full destroy of 26 managed resources and subsequent recreation were tested. The recreation initially encountered an IAM PassRole error, resolved by allowing the node role to be passed to the required EKS/EC2 services. The final cluster became active and application workloads were successfully deployed.

## GitHub Actions Application CI Workflow

The current `.github/workflows/cicd.yml` workflow is **Build and Deploy via Argo CD**:

1. Manually trigger the workflow on `main`.
2. Checkout source and use `GITHUB_SHA` as the image tag.
3. Configure QEMU and Docker Buildx.
4. Authenticate to Docker Hub and build/push AMD64 and ARM64 images with SHA and latest tags.
5. Update `k8s/deployment.yaml` with the SHA-tagged image.
6. Commit and push the manifest using the GitHub Actions bot and `contents: write` permission.
7. Argo CD detects the Git change and synchronizes the cluster automatically.

The application workflow no longer authenticates to AWS or executes kubectl. The infrastructure workflow remains separate. Direct pushes to main are a lab choice; production should use appropriate branch protections and approval processes.

### GitHub Secrets and Variables

| Name | Type | Purpose |
|---|---|---|
| DOCKERHUB_USERNAME | Secret | Docker Hub username |
| DOCKERHUB_TOKEN | Secret | Docker Hub access token |
| AWS_ROLE_ARN | Secret | Legacy direct application deployment role; not used by current CI |
| TERRAFORM_AWS_ROLE_ARN | Variable | Infrastructure OIDC role ARN |
| AWS_REGION | Variable | us-east-1 |
| TF_VERSION | Variable | Terraform version (lab: 1.17.2) |

## Argo CD GitOps

Argo CD v3.6.3 was installed in the `argocd` namespace using the standard non-HA installation. All seven component pods were running; dashboard access uses local port forwarding without an additional load balancer.

| Component | Purpose |
|---|---|
| Application controller | Compare desired and live state; reconcile resources |
| Repository server | Retrieve and render Git manifests |
| Server | API and dashboard |
| Redis | Cache |
| Dex | Authentication integration |
| ApplicationSet controller | Generate applications (not exercised) |
| Notifications controller | Notifications (not configured) |

| Application setting | Value |
|---|---|
| Name / Project | my-web-app / default |
| Repository | https://github.com/ashokvaddevalli/my-web-app.git |
| Revision / Path | main / k8s |
| Destination | https://kubernetes.default.svc |
| Namespace | my-web-app |
| Directory exclude | `{hpa.yaml,pdb.yaml}` |
| Auto-sync / Self-heal | Enabled / Enabled |
| Prune | Disabled |

The existing resources were adopted through manual synchronization after reviewing tracking annotation differences. The initial deployment revision remained unchanged. Subsequent CI runs updated Git and Argo CD deployed the new image without direct CI access to Kubernetes.

### GitOps validation

| Test | Observed result |
|---|---|
| Automated image deployment | SHA `7e1206d...` deployed; two pods running; HTTPS health endpoint healthy |
| Self-healing | Manual scale to one replica; Argo CD restored two |
| Git rollback | Reverted image commit `dc89627` with commit `8612b63`; previous SHA `1468830...` restored |
| Rollback health | Two running pods, zero restarts, healthy HTTPS endpoint |
| Dashboard rollback | Discussed, not performed |

Git-based rollback maintains Git as the source of truth and does not require a new image build. Dashboard rollback requires disabling auto-sync and reconciling Git before re-enabling it. Git polling can introduce a short detection delay; webhooks were not configured.

```bash
kubectl get application my-web-app -n argocd
kubectl get application my-web-app -n argocd -o jsonpath='{.spec.syncPolicy}'; echo
kubectl get deployment my-web-app -n my-web-app -o jsonpath='{.spec.template.spec.containers[0].image}'; echo
```

The Application was created through the dashboard; its declarative YAML and installation automation have not yet been committed. Preserve these before destroying the cluster.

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

| Resource | Request per pod | Limit per pod |
|---|---|---|
| CPU | 100m | 500m |
| Memory | 128Mi | 512Mi |

The container uses Python 3.12 slim and Gunicorn on port 5000. Both Kubernetes probes use `/health`.

## Autoscaling and High Availability

The following HPA, PDB and maintenance results are from the earlier cluster. The current deployment specifies `replicas: 2`, retains topology spread constraints and excludes HPA/PDB from Argo CD. Historical node counts and Availability Zones below do not describe the recreated cluster.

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

An A Alias record points the application subdomain to the AWS Application Load Balancer.

AWS Certificate Manager provides a public SSL/TLS certificate validated through a DNS CNAME record.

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

Prerequisites: AWS account, Terraform, AWS CLI, kubectl, Docker Hub repository, GitHub OIDC provider and infrastructure IAM role, GitHub secrets/variables, Route 53 hosted zone and issued ACM certificate. Adapt account-specific backend settings, IAM ARNs and certificate ARN for a different account.

1. Bootstrap the S3 state bucket separately using `terraform/bootstrap/` and retain its local state securely.
2. Run **Terraform Infrastructure CI/CD** on main with `plan`, then `apply` and confirmation `APPLY`.
3. Configure local Kubernetes access:

```bash
aws eks update-kubeconfig --region us-east-1 --name my-web-app-eks
kubectl get nodes
```

4. Install Argo CD (the lab used the stable installation manifest; pin a compatible release for reproducibility):

```bash
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl get pods -n argocd
kubectl port-forward svc/argocd-server -n argocd 9090:443
```

5. Retrieve the initial admin password privately from `argocd-initial-admin-secret`, open `https://localhost:9090`, log in and rotate the password.
6. Create the Application with the settings above, review the diff, synchronize and enable auto-sync/self-healing. Keep pruning disabled for this lab.
7. Run **Build and Deploy via Argo CD** on main. Verify the manifest commit and automatic synchronization.
8. Update the Route 53 alias to the new ALB after infrastructure recreation; reuse the issued ACM certificate.
9. Verify pods, ingress and HTTPS health.

The current application workflow assumes Argo CD is already installed and configured; Terraform alone does not install it.

## Application Verification

### Check Kubernetes Nodes

```bash
kubectl get nodes -o wide
```

### Check Application Pods

```bash
kubectl get pods -n my-web-app
```

### Check Deployment

```bash
kubectl get deployment -n my-web-app
```

### Check Kubernetes Service

```bash
kubectl get svc -n my-web-app
```

### Check Ingress

```bash
kubectl get ingress -n my-web-app
```

### Check Deployment Rollout

```bash
kubectl rollout status deployment/my-web-app \
  -n my-web-app
```

### Verify DNS Resolution

```bash
dig A app.ashokvaddevalli.xyz +short
```

### Verify HTTPS Access

```bash
curl -i https://app.ashokvaddevalli.xyz/health
```

Expected application response:

```json
{
  "status": "healthy"
}
```

### Verify HTTP-to-HTTPS Redirection

```bash
curl -I http://app.ashokvaddevalli.xyz
```

Expected response if the ALB redirect is active (verify independently of browser HTTPS upgrades):

```text
HTTP/1.1 301 Moved Permanently
Location: https://app.ashokvaddevalli.xyz:443/
```

## Monitoring (Previously Tested)

Prometheus and Grafana were installed using the `kube-prometheus-stack` Helm chart with lab values in `monitoring/prometheus/values.yaml`. Cluster, node, namespace and pod dashboards were verified. A CPU load test demonstrated HPA scaling from two to five replicas and back to two. Grafana was accessed through port forwarding. Monitoring was removed during infrastructure cleanup and is deferred in the current cluster. Loki/Alloy, custom alert delivery and dashboard export were not completed.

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
- [ ] Save declarative Argo CD Application and automate installation.
- [ ] Install and evaluate Rancher (compatibility check pending).
- [ ] Restore HPA/PDB and monitoring when needed.
- [ ] Configure monitoring alerts.
- [ ] Implement AWS cost monitoring and optimization.

## Cost Management

This project uses AWS resources that may incur charges, including Amazon EKS, EC2 worker nodes, Application Load Balancer, public IPv4 addresses and Route 53 hosted zones.

Multi-AZ placement requires additional worker capacity compared with single-node placement. PDB and strict topology constraints can also limit consolidation. Resources should be reviewed regularly and removed when they are no longer required. EKS control plane charges continue even when application replicas are scaled to zero. The demo URL may be unavailable when lab infrastructure is removed.

### Cleanup and recreation

Before Terraform destroy, disable Argo CD auto-sync and remove the Application safely (avoid unintended cascading deletion), then remove application Ingress and wait for the ALB to be deleted. Remove remaining workloads as appropriate. Run the infrastructure workflow with `destroy` and confirmation `DESTROY`. Verify EKS, managed EC2 instances, load balancers, volumes and other billable resources are gone. Retain the S3 state bucket, OIDC roles, hosted zone and ACM certificate if needed for recreation. Route 53 charges may continue and its alias must be updated after recreation. Do not assume all AWS charges have stopped without checking billing and other regions.

## Project Objective

The objective of this project is to demonstrate practical experience in cloud infrastructure, container orchestration, CI/CD automation, Kubernetes networking, secure cloud deployments, DNS management, autoscaling, high availability, planned infrastructure maintenance and modern DevOps practices, infrastructure as code and GitOps continuous delivery.

## Author

**Ashok Vaddevalli**

DevOps | Cloud Engineering | Kubernetes | CI/CD | Infrastructure Automation

- GitHub: https://github.com/ashokvaddevalli
- LinkedIn: https://www.linkedin.com/in/ashokvaddevalli/
