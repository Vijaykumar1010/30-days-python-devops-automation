# Day 9 – AWS EKS with Terraform, Helm and Istio

## Project Overview

This project demonstrates how to provision an Amazon EKS Kubernetes cluster using Terraform, deploy NGINX using Helm, configure Istio service mesh, and securely access AWS services using IAM Roles for Service Accounts (IRSA).

The project is a hands-on DevOps and cloud infrastructure learning exercise.

## Architecture

The architecture consists of:

1. Terraform provisions AWS infrastructure.
2. Amazon EKS manages the Kubernetes cluster.
3. EC2 worker nodes run Kubernetes workloads.
4. Helm installs NGINX and Istio components.
5. Istio Ingress Gateway receives HTTP traffic.
6. Gateway and VirtualService configure traffic routing.
7. NGINX Service forwards requests to NGINX Pods.
8. IRSA provides secure AWS IAM permissions to Kubernetes workloads.

## Technology Stack

| Technology | Purpose |
|---|---|
| AWS | Cloud infrastructure |
| Terraform | Infrastructure as Code |
| Amazon EKS | Managed Kubernetes |
| EC2 | Kubernetes worker nodes |
| VPC | Network isolation |
| IAM | Access management |
| Helm | Kubernetes package management |
| Istio | Service mesh and traffic management |
| NGINX | Web server |
| Kubernetes | Container orchestration |
| IRSA | AWS IAM access for Kubernetes workloads |

## Project Structure

```text
aws-eks-istio-terraform/
├── README.md
├── .gitignore
├── kubernetes/
│   ├── istio-gateway.yaml
│   └── nginx-virtualservice.yaml
└── terraform/
    ├── provider.tf
    ├── main.tf
    ├── vpc.tf
    ├── network.tf
    ├── nat.tf
    ├── eks.tf
    ├── iam.tf
    ├── istiod-values.yaml
    └── .terraform.lock.hcl
```

## Infrastructure Details

- AWS Region: ap-south-1
- EKS Cluster: day9-eks
- Kubernetes Version: 1.36
- Worker Instance Type: t3.small
- Worker Nodes: 2
- NGINX Replicas: 2
- Istio Version: 1.32.2

## How It Works

### 1. Terraform

Terraform provisions the AWS infrastructure, including:

- VPC and subnets
- Networking and NAT
- IAM roles and policies
- EKS cluster
- Managed node group
- OIDC provider and IRSA configuration

Useful commands:

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

### 2. Kubernetes and Helm

Helm is used to install NGINX and Istio components.

Check cluster nodes:

```bash
kubectl get nodes
```

Check workloads:

```bash
kubectl get pods -A
```

Check Helm releases:

```bash
helm list -A
```

### 3. Istio Traffic Management

Istio provides traffic management through its Gateway and VirtualService resources.

Gateway:
- Defines how incoming traffic enters the mesh.
- Configures the HTTP listener.

VirtualService:
- Defines routing rules.
- Routes incoming requests to the NGINX Kubernetes Service.

Apply configurations:

```bash
kubectl apply -f kubernetes/istio-gateway.yaml
kubectl apply -f kubernetes/nginx-virtualservice.yaml
```

### 4. Test NGINX Through Istio

Start port forwarding:

```bash
kubectl port-forward -n istio-system svc/istio-ingressgateway 8080:80
```

Open another terminal:

```bash
curl http://localhost:8080
```

Expected result: NGINX welcome page.

The test traffic follows this path:

```text
Browser / curl
      |
      v
localhost:8080
      |
      v
Istio Ingress Gateway
      |
      v
Gateway Configuration
      |
      v
VirtualService
      |
      v
NGINX Service
      |
      v
NGINX Pods
      |
      v
NGINX Welcome Page
```

The ingress gateway uses ClusterIP in this lab. Port forwarding avoids creating an AWS LoadBalancer for testing.

## IRSA – IAM Roles for Service Accounts

IRSA allows Kubernetes workloads to obtain AWS permissions without storing long-lived AWS access keys inside containers.

In this project:

- Kubernetes Service Account: s3-reader
- IAM Role: day9-s3-reader-role
- Permission: AmazonS3ReadOnlyAccess

The test Pod successfully assumed the intended IAM role and executed an S3 list-buckets command.

## Troubleshooting and Lessons Learned

| Problem | Solution |
|---|---|
| AWS Organizations SCP denied operations | Switched to the correct AWS account/profile |
| EKS API timeout | Updated the allowed public IP CIDR |
| Istio Helm repository returned 403 | Switched to the official Istio chart repository |
| Istiod Pod remained Pending | Reduced resource requests using custom Helm values |
| Worker node memory constraints | Adjusted Istiod resource requirements |
| AWS LoadBalancer cost concern | Used ClusterIP and port forwarding for testing |

## Important Commands

```bash
kubectl get nodes
kubectl get pods -A
kubectl get svc -A
kubectl get gateway
kubectl get virtualservice
kubectl get sa
helm list -A
terraform validate
terraform plan
```

## Interview Questions

**1. What is Terraform?**

Terraform is an Infrastructure as Code tool used to create and manage infrastructure through configuration files.

**2. What is Amazon EKS?**

Amazon EKS is AWS's managed Kubernetes service.

**3. What is Helm?**

Helm is a package manager for Kubernetes that simplifies application deployment and management.

**4. What is Istio?**

Istio is a service mesh that provides traffic management, security, and observability for services.

**5. What is the difference between Gateway and VirtualService?**

Gateway controls incoming traffic into the mesh, while VirtualService defines how traffic is routed to services.

**6. What is IRSA?**

IAM Roles for Service Accounts allows Kubernetes workloads to securely assume AWS IAM roles.

**7. Why use ClusterIP instead of LoadBalancer?**

ClusterIP provides internal cluster access and avoids automatically provisioning an external AWS load balancer.

**8. What is a Kubernetes sidecar?**

A sidecar is an additional container that runs alongside the main application container to provide supporting functionality. Istio uses Envoy proxies for traffic handling.

## Production Improvements

Possible improvements for a production environment:

- Private EKS API access and controlled administrative connectivity.
- External DNS and TLS certificates.
- Highly available node groups.
- Prometheus and Grafana monitoring.
- Centralized logging.
- Istio mTLS and authorization policies.
- CI/CD automation.
- Terraform remote state with locking.
- Cost monitoring and resource optimization.

## Security Notes

Never commit:

- Terraform state files.
- Terraform plan files.
- AWS access keys or secrets.
- Private keys.
- Local credentials.

The `.gitignore` file excludes Terraform state, plans, downloaded providers, and local credentials.

## Learning Outcome

Through this project, I practiced:

- AWS infrastructure provisioning with Terraform.
- EKS cluster and worker node management.
- Helm-based application deployment.
- Istio service mesh installation.
- Gateway and VirtualService configuration.
- Kubernetes sidecar injection.
- AWS IAM integration using IRSA.
- Troubleshooting real infrastructure deployment issues.
