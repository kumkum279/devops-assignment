# DevOps Engineer Technical Assignment — Final Report

## 1. Overview
Brief description of what was built: a sample Node.js/Express API deployed on AWS EC2
(Free Tier), containerized with Docker, delivered via a GitHub Actions CI/CD pipeline,
monitored with CloudWatch, and load tested with k6.

## 2. Architecture
[Insert architecture diagram here]
Describe: GitHub → GitHub Actions → ECR → EC2 (Docker) → CloudWatch/SNS; S3 for
backups/static assets; IAM roles; Security Groups.

## 3. Infrastructure Setup
- Services used: EC2 (t2.micro), S3, ECR, IAM, CloudWatch, SNS, [API Gateway if used]
- Steps taken (summarize from deployment-guide.md)
- Screenshots: EC2 console, S3 bucket, Security Group rules

## 4. CI/CD Pipeline
- Tool: GitHub Actions
- Pipeline stages: test → build → push to ECR → deploy to EC2 via SSH
- Screenshot: successful pipeline run in GitHub Actions tab
- [Insert pipeline diagram / config summary]

## 5. Security
See `security-summary.md` for full detail. Summarize key points:
- IAM least privilege
- Security Group restrictions
- Encryption at rest (S3)
- HTTPS approach

## 6. Monitoring
- CloudWatch dashboard: CPU, memory, disk, network
- Alarms configured: High CPU, High Memory, Status Check Failed → SNS email
- Log collection: application logs shipped to CloudWatch Logs
- Screenshots: dashboard, alarms list, log group

## 7. Load Testing
- Tool: k6
- Test design: ramping VUs 0→10→50→0 over ~3.5 minutes
- Results table:

| Metric | Value |
|---|---|
| Requests/sec (throughput) | |
| Avg response time | |
| p95 response time | |
| p99 response time | |
| Error rate | |
| Peak CPU utilization | |
| Peak memory usage | |

- Graphs: [insert latency-over-time, throughput, error-rate charts from k6/CloudWatch]

## 8. Bottleneck Analysis & Optimizations
- What broke down under load (e.g., CPU credit exhaustion on t2.micro at the 50-VU stage)
- Root cause
- Recommended fixes: caching, compression, instance right-sizing, Auto Scaling Group,
  load balancer, CDN for static assets

## 9. Challenges Faced
- [Document real issues you hit: IAM propagation delays, SG misconfig, SSH key issues, etc.]

## 10. Improvements for Production
- Multi-AZ / Auto Scaling Group instead of single EC2 instance
- WAF + ALB in front of the app
- Infrastructure as Code (Terraform) instead of CLI scripts, for repeatability
- Blue/green or canary deployments
- Centralized structured logging (e.g., JSON logs + CloudWatch Logs Insights queries)

## 11. Deliverables Checklist
- [ ] Git repository
- [ ] Deployment guide
- [ ] Architecture diagram
- [ ] Pipeline configuration
- [ ] Monitoring screenshots
- [ ] Load testing report with graphs
- [ ] Security summary
- [ ] Demo video (5-10 min)
- [ ] This final report
