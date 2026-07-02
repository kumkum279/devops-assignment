# DevOps Assignment — AWS Free Tier Deployment

Sample production-like app deployed on AWS EC2 via Docker, with CI/CD (GitHub Actions),
CloudWatch monitoring, and k6 load testing.

## Structure
```
app/            Sample Express API (Dockerized)
infra/          AWS CLI provisioning scripts (EC2, SG, IAM, S3, ECR) + EC2 bootstrap
.github/workflows/  CI/CD pipeline (build -> ECR -> deploy to EC2)
monitoring/     CloudWatch dashboard + alarms setup
loadtest/       k6 load test script + instructions
docs/           Deployment guide, security summary, final report template
```

## Quick Start
1. `cd infra && ./setup-infra.sh` — provisions AWS resources
2. Add GitHub Actions secrets (see `docs/deployment-guide.md`)
3. Push to `main` — pipeline builds and deploys automatically
4. `cd monitoring && ./setup-monitoring.sh` — dashboard + alarms
5. `cd loadtest && k6 run load-test.js` — load test
6. Fill in `docs/final-report-template.md` with your results and screenshots

See `docs/deployment-guide.md` for full step-by-step instructions.
