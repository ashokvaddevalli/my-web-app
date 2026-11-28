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
| AWS ALB | Application load balancing |
| Amazon Route 53 | DNS management |
| AWS ACM | SSL/TLS certificate management |
| GoDaddy | Domain registration |

## Application Architecture

![AWS EKS application architecture](docs/images/application-architecture.png)

The ALB uses IP target mode to forward application traffic directly to Kubernetes pod IP addresses. Kubernetes Ingress and Service resources define the routing configuration.

## CI/CD Pipeline Architecture

![GitHub Actions CI/CD pipeline](docs/images/cicd-pipeline.png)

## Project Features

- End-to-end CI/CD automation using GitHub Actions.
- Manual workflow execution using workflow_dispatch.
- Multi-architecture Docker image builds supporting AMD64 and ARM64.
- Docker image versioning using Git commit SHA and latest tags.
- Secure AWS authentication using OpenID Connect without long-lived AWS access keys.
- Kubernetes application deployment with two replicas.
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
│   └── ingressclassparams.yaml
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
| Application Replicas | 2 |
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
9. Apply Kubernetes manifests.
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

### Container resource configuration

| Resource | Request per pod | Limit per pod |
|---|---|---|
| CPU | 100m | 500m |
| Memory | 128Mi | 512Mi |

The container uses Python 3.12 slim and Gunicorn on port 5000. Both Kubernetes probes use `/health`.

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

- [ ] Improve application UI and user experience.
- [x] Configure Kubernetes CPU and memory requests and limits.
- [ ] Verify resource utilization under load.
- [ ] Implement Horizontal Pod Autoscaler (HPA).
- [ ] Test automatic worker node scaling.
- [ ] Configure Prometheus for metrics collection.
- [ ] Configure Grafana dashboards.
- [ ] Implement centralized logging using Loki.
- [ ] Implement Argo CD for GitOps-based deployments.
- [ ] Provision AWS infrastructure using Terraform.
- [ ] Integrate SonarQube for code quality analysis.
- [ ] Integrate Trivy for container vulnerability scanning.
- [ ] Implement AWS WAF.
- [ ] Implement deployment rollback strategies.
- [ ] Configure monitoring alerts.
- [ ] Implement AWS cost monitoring and optimization.

## Cost Management

This project uses AWS resources that may incur charges, including Amazon EKS, EC2 worker nodes, Application Load Balancer, public IPv4 addresses and Route 53 hosted zones.

Resources should be reviewed regularly and removed when they are no longer required. EKS control plane charges continue even when application replicas are scaled to zero. The demo URL may be unavailable when lab infrastructure is removed.

## Project Objective

The objective of this project is to demonstrate practical experience in cloud infrastructure, container orchestration, CI/CD automation, Kubernetes networking, secure cloud deployments, DNS management and modern DevOps practices.

## Author

**Ashok Vaddevalli**

DevOps | Cloud Engineering | Kubernetes | CI/CD | Infrastructure Automation

- GitHub: https://github.com/ashokvaddevalli
- LinkedIn: https://www.linkedin.com/in/ashokvaddevalli/
