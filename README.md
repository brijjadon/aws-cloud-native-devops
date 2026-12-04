# AWS Cloud-Native DevOps Project

**AWS + GitHub Actions + Docker + Kubernetes (EKS) + Terraform**

A starter repository that demonstrates an end-to-end cloud-native delivery workflow:
1. Terraform provisions a VPC, Amazon EKS cluster, managed node group, and ECR repository.
2. GitHub Actions builds a Docker image and pushes it to Amazon ECR.
3. GitHub Actions updates the EKS deployment using `kubectl`.
4. Kubernetes runs the app with health checks, resource requests/limits, and an HPA.

> This is infrastructure/application code, not a deployed environment. AWS resources incur charges while running. Review the plan and costs before applying.

## Repository structure

```text
.
├── .github/workflows/
│   ├── ci-cd.yml
│   └── terraform.yml
├── app/
│   ├── src/main.py
│   ├── requirements.txt
│   └── Dockerfile
├── k8s/
│   ├── namespace.yaml
│   ├── configmap.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   └── hpa.yaml
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── providers.tf
│   ├── versions.tf
│   ├── backend.tf.example
│   └── environments/dev/terraform.tfvars
├── scripts/
└── README.md
```

## Prerequisites

- AWS account and permissions to create VPC, IAM, EKS, EC2, and ECR resources
- AWS CLI v2 configured locally
- Terraform >= 1.6
- kubectl compatible with the EKS Kubernetes version
- Docker
- Git and a GitHub repository

## 1. Create the AWS infrastructure

```bash
cd terraform
terraform init
terraform fmt -recursive
terraform validate
terraform plan -var-file=environments/dev/terraform.tfvars
terraform apply -var-file=environments/dev/terraform.tfvars
```

Confirm the plan before typing `yes`. Provisioning EKS and NAT Gateway can take several minutes and creates billable resources.

Get the outputs:

```bash
terraform output
```

Connect kubectl:

```bash
aws eks update-kubeconfig --region ap-south-1 --name cloud-native-demo-dev
kubectl get nodes
```

The example opens the EKS public API endpoint to `0.0.0.0/0` for ease of lab setup. Restrict `cluster_endpoint_public_access_cidrs` in `terraform/main.tf` to your trusted public IP/CIDR before using it beyond a temporary lab.

## 2. Configure GitHub Actions authentication (OIDC)

Do not store long-lived AWS access keys in GitHub. Create an IAM OIDC provider for `token.actions.githubusercontent.com`, then create an IAM role trusted only by your repository and branch.

Example trust policy (replace the account ID, organization/user, and repository):

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"
    },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {
        "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
        "token.actions.githubusercontent.com:sub": "repo:OWNER/REPOSITORY:ref:refs/heads/main"
      }
    }
  }]
}
```

Attach permissions scoped to the resources this pipeline needs:
- ECR authentication and push actions for this repository
- `eks:DescribeCluster`
- Kubernetes RBAC access for the role (grant the role access to the cluster and namespace)

Add this GitHub repository secret:

| Secret | Value |
|---|---|
| `AWS_GITHUB_ACTIONS_ROLE_ARN` | ARN of the IAM role created for GitHub OIDC |

The role must also be granted EKS access. The Terraform module grants the identity running Terraform cluster creator admin permissions; that does not automatically grant a different GitHub role Kubernetes permissions. Add the GitHub role through EKS Access Entries or the EKS access configuration, and map it to an appropriate access policy/RBAC role.

## 3. Check workflow values

The sample workflows use:
- Region: `ap-south-1`
- Cluster: `cloud-native-demo-dev`
- ECR repository: `cloud-native-demo-dev`
- Branch: `main`

If you change Terraform naming or region, update the workflow environment values to match the Terraform outputs.

## 4. Push the repository to GitHub

```bash
git init
git add .
git commit -m "Initial AWS cloud-native DevOps project"
git branch -M main
git remote add origin https://github.com/OWNER/REPOSITORY.git
git push -u origin main
```

After the infrastructure exists and GitHub OIDC/EKS permissions are configured, push an application change to `main` or manually run **Build and Deploy to Amazon EKS** in GitHub Actions.

## 5. Verify the application

```bash
kubectl get pods -n cloud-native-demo
kubectl get svc -n cloud-native-demo
kubectl rollout status deployment/demo-app -n cloud-native-demo
kubectl port-forward svc/demo-app 8080:80 -n cloud-native-demo
```

Open `http://localhost:8080` in your browser. Health endpoint: `http://localhost:8080/health`.

## 6. Optional AWS Load Balancer ingress

`k8s/ingress.yaml` is optional. Before applying it:
1. Install the AWS Load Balancer Controller for your EKS cluster.
2. Configure its IAM permissions using IRSA or EKS Pod Identity.
3. Replace `demo.example.com` with a DNS name you control.
4. Apply with `kubectl apply -f k8s/ingress.yaml`.

The Terraform code in this starter does not install the controller or configure DNS/TLS automatically.

## 7. Clean up to avoid ongoing charges

Delete the Kubernetes app (optional), then destroy Terraform-managed infrastructure:

```bash
cd terraform
terraform destroy -var-file=environments/dev/terraform.tfvars
```

Check the AWS console for any separately created resources (for example, manually created IAM OIDC roles or controller resources) and remove them when no longer needed. ECR images may remain depending on resource lifecycle and deletion settings.

## Notes and production hardening

- Pin GitHub Actions to reviewed commit SHAs for production.
- Use a remote encrypted/versioned S3 backend and state locking; `backend.tf.example` is a template, not active configuration.
- Restrict EKS API CIDRs; consider private-only endpoint access.
- Use least-privilege IAM and Kubernetes RBAC.
- Add image signing, vulnerability scanning gates, secret management, monitoring, alerting, backups, and a controlled promotion process.
- The HPA requires metrics-server to be available in the cluster.
- Confirm the EKS Kubernetes version is supported in your target AWS region before applying.
