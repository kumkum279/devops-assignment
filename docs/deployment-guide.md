# Deployment Guide

## Architecture Overview
GitHub (source) → GitHub Actions (CI/CD) → Amazon ECR (image registry) →
EC2 (t2.micro, Docker) ← Security Group (least privilege) ← IAM Role (scoped)
App writes logs/metrics → CloudWatch (dashboard + alarms → SNS email)
S3 bucket → static assets / backups

## Prerequisites
- AWS account (Free Tier)
- AWS CLI v2 installed and configured (`aws configure`)
- GitHub repository with this code pushed
- Docker installed locally (for testing the image before pushing)

## Step 1 — Provision Infrastructure
```bash
cd infra
chmod +x setup-infra.sh
./setup-infra.sh
```
This creates: S3 bucket, ECR repo, key pair, security group (SSH restricted to your IP,
80/443 open), IAM role (ECR read-only + CloudWatch agent + scoped S3), and launches the
EC2 instance with the bootstrap `user-data.sh` (installs Docker + CloudWatch Agent).

Note the printed **Instance ID**, **Public IP**, **S3 bucket name**, and **ECR repo URI** —
you need these for the next steps.

## Step 2 — Configure GitHub Actions Secrets
In your repo: Settings → Secrets and variables → Actions → New repository secret.

| Secret | Value |
|---|---|
| `AWS_ACCESS_KEY_ID` | From an IAM user with ECR push + minimal deploy permissions (not root) |
| `AWS_SECRET_ACCESS_KEY` | Same IAM user |
| `EC2_HOST` | Public IP from Step 1 |
| `EC2_SSH_KEY` | Contents of the `.pem` file generated in Step 1 |
| `ECR_REGISTRY` | e.g. `123456789012.dkr.ecr.us-east-1.amazonaws.com` |

## Step 3 — Push to `main`
The `.github/workflows/ci-cd.yml` pipeline will:
1. Install deps and run tests
2. Build the Docker image
3. Push to ECR (tagged with commit SHA + `latest`)
4. SSH into EC2, pull the new image, and restart the container

## Step 4 — Verify
```bash
curl http://<EC2_PUBLIC_IP>/health
curl http://<EC2_PUBLIC_IP>/api/data
```

## Step 5 — HTTPS (optional but scored)
Fastest Free-Tier-friendly path: put a Certificate Manager cert + Application Load
Balancer in front of the EC2 instance (ALB has its own free tier hours), or use
Caddy/nginx with Let's Encrypt directly on the instance if you have a domain name
pointed at the EC2 Elastic IP. Document whichever you choose in the security summary.

## Step 6 — Monitoring
```bash
cd monitoring
# edit setup-monitoring.sh: set INSTANCE_ID and ALARM_EMAIL
chmod +x setup-monitoring.sh
./setup-monitoring.sh
```
Then take screenshots of: CloudWatch Dashboard, the 3 alarms in `OK`/`ALARM` state,
and the log group `/devops-assignment/app` showing collected logs.

## Step 7 — Load Testing
See `loadtest/README.md`.

## Cleanup (avoid charges after submission)
```bash
aws ec2 terminate-instances --instance-ids <INSTANCE_ID>
aws s3 rb s3://<BUCKET_NAME> --force
aws ecr delete-repository --repository-name devops-assignment-app --force
aws iam delete-role --role-name devops-assignment-ec2-role   # detach policies first
```
