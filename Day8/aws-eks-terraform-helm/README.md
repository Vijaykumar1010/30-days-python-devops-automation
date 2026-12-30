# Day 8 – AWS EKS Deployment Using Terraform and Helm

## 1. Project Overview

### Project objective

Build and deploy a Kubernetes environment on AWS using Terraform, then deploy an NGINX application using Helm.

This project demonstrates how DevOps engineers automate cloud infrastructure, manage Kubernetes clusters, deploy applications and troubleshoot production-like failures.

**Technologies used**

- AWS
- Terraform
- Amazon EKS
- Amazon EC2
- VPC, Subnets, Internet Gateway and NAT Gateway
- IAM
- Kubernetes
- kubectl
- Helm
- NGINX
- Linux / Ubuntu WSL

## 2. Architecture

The infrastructure follows this general architecture:

```text
Developer Laptop
      |
      | Terraform
      v
    AWS Cloud
      |
      v
     VPC
  10.0.0.0/16
      |
      +----------------------+
      |                      |
  Public Subnets         Private Subnets
      |                      |
 Internet Gateway        NAT Gateway
                             |
                             v
                        EKS Node Group
                         EC2 Workers
                             |
                             v
                        EKS Cluster
                             |
                       Kubernetes
                             |
                         Helm Chart
                             |
                           NGINX
```

The EKS control plane is managed by AWS. Worker nodes run in the private subnets.

## 3. What We Built

### AWS infrastructure

| Component | Purpose |
|---|---|
| VPC | Isolated AWS network |
| Public subnets | Host public-facing network resources |
| Private subnets | Host worker nodes |
| Internet Gateway | Internet connectivity for public subnets |
| NAT Gateway | Outbound internet connectivity for private resources |
| Route tables | Control network traffic |
| IAM roles | Give EKS and worker nodes required permissions |
| EKS cluster | Managed Kubernetes control plane |
| Managed node group | EC2 worker nodes |

### Kubernetes application

- Created an NGINX Helm chart.
- Configured two application replicas.
- Used the NGINX container image `nginx:1.27`.
- Created a ClusterIP service.
- Configured readiness and liveness probes.
- Deployed the application into Kubernetes.

## 4. Terraform – Infrastructure as Code

### Definition

Terraform is an Infrastructure as Code (IaC) tool.

Instead of manually creating AWS resources using the AWS Console, we describe the desired infrastructure in configuration files.

### What does Terraform do?

1. Reads the configuration.
2. Connects to the cloud provider.
3. Checks the existing infrastructure.
4. Calculates the required changes.
5. Creates, updates or deletes resources.

### Important Terraform commands

| Command | Function | When to use |
|---|---|---|
| `terraform init` | Initializes the project and downloads providers | First setup or backend/provider changes |
| `terraform fmt` | Formats Terraform files | Before committing |
| `terraform validate` | Checks configuration syntax and structure | Before planning |
| `terraform plan` | Shows proposed infrastructure changes | Before applying |
| `terraform apply` | Creates or updates infrastructure | When changes are approved |
| `terraform state list` | Lists resources tracked in state | Troubleshooting |
| `terraform output` | Displays configured outputs | After deployment |
| `terraform destroy` | Deletes managed infrastructure | When the environment is no longer required |

### Terraform state

Terraform state is Terraform's record of the infrastructure it manages.

Think of it as an inventory register.

If Terraform creates an EKS cluster, it records that resource in its state.

**Why is state important?**

- Tracks managed resources.
- Maps configuration to real AWS resources.
- Helps calculate infrastructure changes.
- Prevents Terraform from blindly recreating existing resources.

Never upload Terraform state files to a public GitHub repository.

## 5. AWS VPC and Networking

### VPC

**Definition:** Virtual Private Cloud is an isolated network inside AWS.

**Function:** Provides control over IP ranges, subnets, routing and network connectivity.

Our VPC CIDR:

`10.0.0.0/16`

### Public subnet

A public subnet has a route to an Internet Gateway.

**When to use:** Public-facing resources such as internet-facing load balancers and NAT Gateways.

### Private subnet

A private subnet does not directly route internet traffic through an Internet Gateway.

**When to use:** Application servers, Kubernetes worker nodes and databases that should not be directly accessible from the internet.

### Internet Gateway

Provides internet connectivity for resources in public subnets when routing and security rules allow it.

### NAT Gateway

Allows resources in private subnets to initiate outbound internet connections without allowing unsolicited inbound internet connections.

Example: A private EC2 worker node needs to download a container image or software package.

The NAT Gateway allows outbound connectivity.

**Important:** NAT Gateways have ongoing hourly and data-processing costs.

## 6. IAM Roles and Policies

### IAM

Identity and Access Management controls who or what can access AWS resources.

### IAM role

A role provides temporary permissions to an AWS service or trusted identity.

We created separate roles for:

- EKS cluster.
- EKS worker nodes.

### Important policies

| Policy | Purpose |
|---|---|
| AmazonEKSClusterPolicy | Permissions required by the EKS cluster |
| AmazonEKSWorkerNodePolicy | Permissions required by worker nodes |
| AmazonEKS_CNI_Policy | Permissions for the Amazon VPC CNI networking plugin |
| AmazonEC2ContainerRegistryReadOnly | Allows nodes to pull images from ECR |

**Interview point:** IAM roles and policies follow the principle of least privilege. Give each service only the permissions it requires.

## 7. Amazon EKS

### Definition

Amazon Elastic Kubernetes Service is AWS's managed Kubernetes service.

### What does EKS do?

AWS manages the Kubernetes control plane, while worker nodes execute application workloads.

### Control plane

The control plane manages the Kubernetes cluster.

It is responsible for:

- Scheduling workloads.
- Maintaining desired state.
- Managing cluster API operations.
- Monitoring cluster resources.

### Worker nodes

Worker nodes are compute machines that run Kubernetes Pods.

In this project, we used an EKS managed node group with:

- Instance type: `t3.small`
- Capacity type: `ON_DEMAND`
- Desired capacity: 2
- Minimum capacity: 2
- Maximum capacity: 2

### Verify the cluster

```bash
aws eks describe-cluster \
  --name day8-eks \
  --region ap-south-1 \
  --query 'cluster.status'
```

Expected result:

```text
"ACTIVE"
```

### Configure kubectl

```bash
aws eks update-kubeconfig \
  --region ap-south-1 \
  --name day8-eks
```

### Verify worker nodes

```bash
kubectl get nodes -o wide
```

Expected status:

```text
Ready
```

### Verify system Pods

```bash
kubectl get pods -n kube-system
```

Important system components include:

- CoreDNS
- kube-proxy
- aws-node

## 8. Kubernetes Fundamentals

### Pod

A Pod is the smallest deployable unit in Kubernetes.

It contains one or more containers.

### Deployment

A Deployment manages application replicas and helps maintain the desired number of Pods.

Example:

```yaml
replicaCount: 2
```

This means Kubernetes should maintain two application replicas.

### Service

A Service provides a stable network endpoint for accessing application Pods.

We used:

```yaml
service:
  type: ClusterIP
  port: 80
```

**ClusterIP:** Exposes the application internally inside the Kubernetes cluster.

### Readiness probe

Checks whether a container is ready to receive traffic.

### Liveness probe

Checks whether a container is healthy and should continue running.

### Useful commands

```bash
kubectl get pods
kubectl get deployments
kubectl get services
kubectl describe pod <pod-name>
kubectl logs <pod-name>
kubectl get events --sort-by=.metadata.creationTimestamp
```

## 9. Helm – Kubernetes Package Manager

### Definition

Helm is a package manager for Kubernetes.

Think of Helm as a tool that packages Kubernetes YAML files into a reusable application chart.

### Why use Helm?

Without Helm, we may manually manage multiple Kubernetes YAML files.

Helm helps us:

- Package Kubernetes resources.
- Reuse deployment templates.
- Change application configurations.
- Upgrade application releases.
- Roll back deployments.

### Create a Helm chart

```bash
helm create nginx-app
```

### Chart structure

```text
nginx-app/
├── Chart.yaml
├── charts/
├── templates/
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── hpa.yaml
│   └── serviceaccount.yaml
└── values.yaml
```

### Important files

**Chart.yaml**

Contains chart metadata such as its name and version.

**values.yaml**

Contains configurable application settings.

**templates/**

Contains Kubernetes resource templates.

### Our NGINX configuration

```yaml
replicaCount: 2

image:
  repository: nginx
  pullPolicy: IfNotPresent
  tag: "1.27"

service:
  type: ClusterIP
  port: 80
```

### Validate the chart

```bash
helm lint ./nginx-app
```

### Render Kubernetes YAML

```bash
helm template nginx-release ./nginx-app
```

### Install the release

```bash
helm install nginx-release ./nginx-app
```

### Upgrade the release

```bash
helm upgrade nginx-release ./nginx-app
```

### Check releases

```bash
helm list
helm status nginx-release
helm get values nginx-release
```

## 10. Deploy and Test NGINX

### Check application deployment

```bash
kubectl get deployments
kubectl get pods
kubectl get svc
```

Expected application configuration:

- Two NGINX replicas.
- Pods in Running and Ready state.
- ClusterIP service on port 80.

### Access NGINX using port forwarding

```bash
kubectl port-forward svc/nginx-release-nginx-app 8080:80
```

Open another terminal and execute:

```bash
curl -I http://localhost:8080
```

Expected response:

```text
HTTP/1.1 200 OK
```

You can also open:

`http://localhost:8080`

The NGINX welcome page should appear.

**Important:** Port forwarding is temporary local access. It does not create a public internet endpoint.

## 11. Intentional Failure – CrashLoopBackOff

One important learning exercise was deliberately introducing an application failure.

### What we changed

In the Helm Deployment template, we added:

```yaml
command: ["/bin/sh", "-c", "exit 1"]
```

### What does this command do?

- `/bin/sh` starts a shell.
- `-c` tells the shell to execute a command.
- `exit 1` terminates the process with an error status.

This overrides the normal NGINX startup command.

### What happened?

The NGINX container started and immediately exited.

Kubernetes attempted to restart the container.

After repeated failures, the Pod entered:

`CrashLoopBackOff`

### Definition

CrashLoopBackOff means Kubernetes repeatedly tried to restart a failing container and is increasing the delay between restart attempts.

### Troubleshooting commands

```bash
kubectl get pods
```

```bash
kubectl describe pod <pod-name>
```

```bash
kubectl logs <pod-name>
```

```bash
kubectl logs <pod-name> --previous
```

### Error observed

```text
State:       Terminated
Reason:      Error
Exit Code:   1
```

### Root cause

The command explicitly terminated the container with exit code 1.

### Why were logs blank?

The command `exit 1` does not print anything.

Therefore, Kubernetes had no application output to display.

This is an important troubleshooting lesson:

**Blank logs do not always mean the application is healthy.**

Check Pod events, container state, exit code and restart count as well.

### Recovery

We removed the intentional failure command from `deployment.yaml`.

The NGINX image's default startup command was restored.

Then we ran:

```bash
helm lint ./nginx-app

helm template nginx-release ./nginx-app

helm upgrade nginx-release ./nginx-app
```

Verify recovery:

```bash
kubectl rollout status deployment/nginx-release-nginx-app

kubectl get deployments

kubectl get pods
```

The desired result is two healthy NGINX replicas.

## 12. Important Errors and Lessons Learned

| Problem | Root cause | Solution |
|---|---|---|
| AWS credentials not available | CLI profile not configured correctly | Configure and verify AWS profile |
| AWS Organizations explicit deny | Organization SCP restrictions | Investigate account and organization permissions |
| EKS API timeout | Public access CIDR did not match current IP | Update the allowed CIDR securely |
| Terraform showed cluster replacement | Cluster was marked tainted | Verify AWS resource and untaint only when appropriate |
| kubectl connection issue | Incorrect Kubernetes context or cluster connectivity | Check kubeconfig and current context |
| Helm release not found | Release had not yet been installed | Install before querying release values |
| CrashLoopBackOff | Container exited with code 1 | Remove intentional failing command |
| Blank container logs | Process exited without printing output | Use describe, events and exit code |

### Useful troubleshooting commands

```bash
aws sts get-caller-identity

aws configure list

kubectl config current-context

kubectl get nodes

kubectl get pods -A

kubectl get events -A \
  --sort-by=.metadata.creationTimestamp

terraform state list

terraform plan
```

## 13. GitHub Version Control

Git is used to track source-code changes.

GitHub stores and shares the project repository.

Before committing, verify that Terraform state and credentials are excluded.

Example `.gitignore`:

```gitignore
.terraform/

*.tfstate
*.tfstate.*

*.tfvars
*.tfvars.json

*.tfplan
tfplan

*.pem
.env
.env.*

crash.log
kubeconfig
```

Keep `.terraform.lock.hcl` committed for reproducible provider selections.

Never commit:

- AWS access keys.
- AWS secret keys.
- Terraform state.
- Sensitive variable files.
- Private SSH keys.

Useful commands:

```bash
git status

git add README.md

git diff --cached --check

git commit -m "docs: add Day 8 AWS EKS Terraform and Helm guide"

git push
```

Use the correct repository and branch after verifying the Git remote.

## 14. AWS Cleanup – Terraform Destroy

Cloud resources can generate charges even when the application is not being used.

Important cost-generating resources include:

- EKS cluster.
- EC2 worker nodes.
- NAT Gateway.
- Public IPv4 addresses.
- EBS volumes.
- CloudWatch logs.

### Step 1: Verify AWS account

```bash
aws sts get-caller-identity
```

### Step 2: Verify Terraform workspace

```bash
terraform workspace show
```

### Step 3: Inspect managed resources

```bash
terraform state list
```

### Step 4: Check Helm release

If Helm was installed manually and is not managed by Terraform:

```bash
helm uninstall nginx-release
```

### Step 5: Generate a destruction plan

```bash
terraform plan -destroy -out=destroy.tfplan
```

Inspect it:

```bash
terraform show destroy.tfplan
```

Confirm that the plan contains only the intended Day 8 infrastructure.

### Step 6: Execute destruction

```bash
terraform apply destroy.tfplan
```

### Step 7: Verify cleanup

```bash
terraform state list
```

Also verify in AWS that the Day 8 EKS cluster, node group, NAT Gateway and VPC resources have been removed.

**Important:** Do not delete Terraform state before destruction is complete. Keep a safe backup until cleanup is verified.

## 15. Interview Questions

**Q1. What is Terraform?**

Terraform is an Infrastructure as Code tool used to provision and manage cloud infrastructure through declarative configuration.

**Q2. What is the difference between a public and private subnet?**

A public subnet has a route to an Internet Gateway. A private subnet does not directly route internet traffic through an Internet Gateway.

**Q3. What is Amazon EKS?**

Amazon EKS is AWS's managed Kubernetes service. AWS manages the control plane, while worker nodes run application workloads.

**Q4. What is a Kubernetes Pod?**

A Pod is the smallest deployable unit in Kubernetes and contains one or more containers.

**Q5. What is a Deployment?**

A Deployment manages application replicas and maintains the desired state of Pods.

**Q6. What is CrashLoopBackOff?**

It indicates that a container repeatedly exits and Kubernetes is delaying subsequent restart attempts.

**Q7. How did you troubleshoot the NGINX failure?**

I checked the Pod status, container state, exit code, logs and previous logs. I identified the intentional `exit 1` command as the root cause, removed it and upgraded the Helm release.

**Q8. Why use Helm instead of manually applying YAML files?**

Helm packages Kubernetes resources into reusable charts and makes application installation, configuration, upgrades and rollback easier.

**Q9. What is Terraform state?**

Terraform state records the resources managed by Terraform and maps them to real infrastructure.

**Q10. What is the purpose of a NAT Gateway?**

It provides outbound internet connectivity for private subnet resources without exposing them to unsolicited inbound internet connections.

## 16. What I Learned

Through this project, I practised:

1. Creating AWS networking using Terraform.
2. Understanding IAM roles and permissions.
3. Provisioning an EKS cluster and managed node group.
4. Configuring kubectl authentication.
5. Understanding Kubernetes Pods, Deployments and Services.
6. Creating and deploying Helm charts.
7. Accessing NGINX using port forwarding.
8. Simulating CrashLoopBackOff.
9. Identifying root causes using Kubernetes troubleshooting commands.
10. Understanding Terraform state and infrastructure cleanup.
11. Managing project code and documentation using Git.

## 17. Final Project Outcome

The objective was to build an AWS EKS environment using Terraform, deploy NGINX using Helm, intentionally introduce a container failure, troubleshoot it and recover the application.

This project provides practical experience with cloud infrastructure automation, Kubernetes application deployment and incident troubleshooting.

---

**Project:** Day 8 – AWS EKS Terraform and Helm

**Cloud provider:** AWS

**Region:** ap-south-1

**Cluster:** day8-eks

**Application:** NGINX

**Container image:** nginx:1.27

**Application replicas:** 2
