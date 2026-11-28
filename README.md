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

```mermaid
flowchart TD
    User[End User / Browser]
    DNS[Amazon Route 53]
    ALB[AWS Application Load Balancer]
    HTTP[HTTP Listener - Port 80]
    HTTPS[HTTPS Listener - Port 443]
    ACM[AWS Certificate Manager]
    Ingress[Kubernetes Ingress]
    Service[ClusterIP Service - Port 80]
    Pod1[Flask Pod 1 - Port 5000]
    Pod2[Flask Pod 2 - Port 5000]

    User --> DNS
    DNS -. DNS Resolution .-> ALB
    User --> ALB
    ALB --> HTTP
    ALB --> HTTPS
    HTTP -. 301 Redirect .-> HTTPS
    ACM -. SSL/TLS Certificate .-> HTTPS
    HTTPS -. Routing Configuration .-> Ingress
    Ingress -. Backend Configuration .-> Service
    Service -. Pod Selection .-> Pod1
    Service -. Pod Selection .-> Pod2
    HTTPS --> Pod1
    HTTPS --> Pod2
```

The ALB uses IP target mode to forward application traffic directly to Kubernetes pod IP addresses. Kubernetes Ingress and Service resources define the routing configuration.

## CI/CD Pipeline Architecture

```mermaid
flowchart LR
    A[GitHub Repository] --> B[GitHub Actions]
    B --> C[Build Docker Image]
    C --> D[Push to Docker Hub]
    D --> E[Authenticate to AWS using OIDC]
    E --> F[Deploy to Amazon EKS]
    F --> G[Kubernetes Rolling Update]
    G --> H[Deployment Verification]
```

## Project Features

- End-to-end CI/CD automation using GitHub Actions.
- Manual workflow execution using workflow_dispatch.
- Multi-architecture Docker image builds supporting AMD64 and ARM64.
- Docker image versioning using Git commit SHA and latest tags.
- Secure AWS authentication using OpenID Connect without long-lived AWS access keys.
- Kubernetes application deployment with two replicas.
- EKS Auto Mode infrastructure management.
- Kubernetes rolling deployments.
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
├── k8s/
│   ├── namespace.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── ingressclass.yaml
│   └── ingressclassparams.yaml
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

### Configure Kubernetes Access

```bash
aws eks update-kubeconfig \
  --region us-east-1 \
  --name my-web-app-eks
```

### Trigger the CI/CD Pipeline

1. Navigate to the GitHub repository.
2. Open the Actions tab.
3. Select the application deployment workflow.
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

Expected response:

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
- Kubernetes namespace isolation.
- ClusterIP service for internal application service configuration.
- Application health checks and Kubernetes probes.

## Future Enhancements

- [ ] Improve application UI and user experience.
- [ ] Configure Kubernetes CPU and memory requests and limits.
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

Resources should be reviewed regularly and removed when they are no longer required.

## Project Objective

The objective of this project is to demonstrate practical experience in cloud infrastructure, container orchestration, CI/CD automation, Kubernetes networking, secure cloud deployments, DNS management and modern DevOps practices.

## Author

**Ashok Vaddevalli**

DevOps | Cloud Engineering | Kubernetes | CI/CD | Infrastructure Automation

- GitHub: https://github.com/ashokvaddevalli
- LinkedIn: https://www.linkedin.com/in/ashokvaddevalli/
