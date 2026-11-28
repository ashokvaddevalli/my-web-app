# AWS EKS – End-to-End DevOps Project

## Project Overview

This project demonstrates an end-to-end DevOps implementation for a Python Flask web application deployed on Amazon Elastic Kubernetes Service (EKS) using EKS Auto Mode.

The application is containerized using Docker, published to Docker Hub, and deployed to Kubernetes through an automated GitHub Actions CI/CD pipeline.

The application is exposed through an AWS Application Load Balancer (ALB) with a custom domain managed by Amazon Route 53 and secured using an AWS Certificate Manager (ACM) SSL/TLS certificate.

**Application URL:** https://app.ashokvaddevalli.xyz

## Technologies Used

| Technology | Purpose |
|---|---|
| Python Flask | Web application development |
| Gunicorn | Python application server |
| Docker | Application containerization |
| Docker Hub | Container image registry |
| GitHub | Source code management |
| GitHub Actions | CI/CD automation |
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

The existing diagrams illustrate the original deployment and pipeline architecture. The autoscaling and high availability sections below describe the subsequent enhancements.

## Project Features

- End-to-end CI/CD automation using GitHub Actions.
- Manual workflow execution using workflow_dispatch.
- Multi-architecture Docker image builds supporting AMD64 and ARM64.
- Docker image versioning using Git commit SHA and latest tags.
- Secure AWS authentication using OpenID Connect without long-lived AWS access keys.
- Horizontal Pod Autoscaler (HPA) with 2–5 application replicas and a 50% CPU utilization target.
- Automatic worker node provisioning and consolidation using EKS Auto Mode.
- Multi-AZ pod distribution using topology spread constraints across zones and hostnames.
- Revision-aware pod distribution during rolling deployments.
- Pod Disruption Budget (PDB) allowing a maximum of one unavailable replica during voluntary evictions.
- Validated planned worker node maintenance and automatic recovery.
- EKS Auto Mode infrastructure management.
- Kubernetes rolling deployments.
- CPU and memory requests and limits.
- Workflow concurrency control that cancels overlapping runs.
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
│       └── cicd.yml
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
| Application Replicas | 2–5 (HPA managed) |
| HPA CPU Target | 50% |
| NodePools | system, general-purpose |
| Application Availability Zones | us-east-1b and us-east-1d (observed during testing) |
| Pod Disruption Budget | maxUnavailable: 1 |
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

## GitHub Actions CI/CD Workflow

The CI/CD pipeline performs the following activities:

1. Checkout the application source code.
2. Configure QEMU and Docker Buildx.
3. Authenticate to Docker Hub.
4. Build multi-architecture Docker images.
5. Tag images using the Git commit SHA and latest tag.
6. Push Docker images to Docker Hub.
7. Authenticate to AWS using IAM and OIDC.
8. Configure Kubernetes access using AWS CLI.
9. Apply Kubernetes manifests, including HPA and PDB.
10. Update the deployment with the newly built Docker image.
11. Verify Kubernetes rollout status.

### GitHub Secrets

The following secrets are configured in the GitHub repository:

| Secret | Description |
|---|---|
| DOCKERHUB_USERNAME | Docker Hub username |
| DOCKERHUB_TOKEN | Docker Hub access token |
| AWS_ROLE_ARN | AWS IAM role for GitHub Actions OIDC authentication |

No permanent AWS access keys are stored in GitHub.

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
| HorizontalPodAutoscaler | CPU-based application replica scaling |
| PodDisruptionBudget | Limits voluntary pod evictions |

### Container resource configuration

| Resource | Request per pod | Limit per pod |
|---|---|---|
| CPU | 100m | 500m |
| Memory | 128Mi | 512Mi |

The container uses Python 3.12 slim and Gunicorn on port 5000. Both Kubernetes probes use `/health`.

## Autoscaling and High Availability

### Horizontal Pod Autoscaler (HPA)

The `k8s/hpa.yaml` manifest targets the application Deployment using CPU metrics from Metrics Server. The Deployment does not specify a fixed replica count because HPA manages it.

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

Prerequisites: an existing EKS Auto Mode cluster, appropriately tagged public subnets, GitHub OIDC IAM role and EKS access entry, Docker Hub repository, Route 53 hosted zone, and an issued ACM certificate in the same region as the ALB. AWS infrastructure is configured separately; this repository does not yet provision it. For a different AWS account, replace the certificate ARN in `k8s/ingressclassparams.yaml` and configure the appropriate GitHub secrets.

### Configure Kubernetes Access

```bash
aws eks update-kubeconfig \
  --region us-east-1 \
  --name my-web-app-eks
```

### Trigger the CI/CD Pipeline

1. Navigate to the GitHub repository.
2. Open the Actions tab.
3. Select **Build and Deploy to Amazon EKS** (`.github/workflows/cicd.yml`).
4. Click Run workflow.
5. Select the main branch.
6. Monitor the build and deployment stages.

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
- [ ] Configure Prometheus for metrics collection.
- [ ] Configure Grafana dashboards.
- [ ] Implement centralized logging using Loki and Grafana Alloy.
- [ ] Implement Argo CD for GitOps-based deployments.
- [ ] Provision AWS infrastructure using Terraform.
- [ ] Integrate SonarQube for code quality analysis.
- [ ] Integrate Trivy for container vulnerability scanning.
- [ ] Implement AWS WAF (optional).
- [ ] Implement deployment rollback strategies.
- [ ] Configure monitoring alerts.
- [ ] Implement AWS cost monitoring and optimization.

## Cost Management

This project uses AWS resources that may incur charges, including Amazon EKS, EC2 worker nodes, Application Load Balancer, public IPv4 addresses and Route 53 hosted zones.

Multi-AZ placement requires additional worker capacity compared with single-node placement. PDB and strict topology constraints can also limit consolidation. Resources should be reviewed regularly and removed when they are no longer required. EKS control plane charges continue even when application replicas are scaled to zero. The demo URL may be unavailable when lab infrastructure is removed.

## Project Objective

The objective of this project is to demonstrate practical experience in cloud infrastructure, container orchestration, CI/CD automation, Kubernetes networking, secure cloud deployments, DNS management, autoscaling, high availability, planned infrastructure maintenance and modern DevOps practices.

## Author

**Ashok Vaddevalli**

DevOps | Cloud Engineering | Kubernetes | CI/CD | Infrastructure Automation

- GitHub: https://github.com/ashokvaddevalli
- LinkedIn: https://www.linkedin.com/in/ashokvaddevalli/
