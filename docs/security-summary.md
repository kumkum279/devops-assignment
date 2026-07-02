# Security Summary

## IAM
- EC2 instance uses a dedicated IAM role (`devops-assignment-ec2-role`), not root/user credentials.
- Role permissions scoped to: `AmazonEC2ContainerRegistryReadOnly` (pull images only),
  `CloudWatchAgentServerPolicy` (metrics/logs only), and an inline policy granting
  `s3:GetObject/PutObject/ListBucket` restricted to the single project bucket ARN — no
  wildcard resource access.
- Separate IAM user (not root) used for GitHub Actions, with permissions limited to
  ECR push and the specific actions the pipeline needs.

## Network / Security Groups
- Inbound SSH (22) restricted to the deployer's IP `/32` only — not open to `0.0.0.0/0`.
- Inbound HTTP (80) / HTTPS (443) open to the internet, as required for a public API.
- No other inbound ports opened.
- Outbound left default (all) to allow Docker/ECR/package updates.

## Data Protection
- S3 bucket: default encryption at rest (AES-256, SSE-S3) enabled.
- S3 bucket: all public access blocked (`BlockPublicAcls`, `IgnorePublicAcls`,
  `BlockPublicPolicy`, `RestrictPublicBuckets` all `true`).
- Secrets (AWS keys, SSH private key) stored only in GitHub Actions encrypted secrets,
  never committed to the repository.

## Transport Security
- [Fill in based on what you implemented: ALB + ACM certificate, or nginx/Caddy +
  Let's Encrypt] — describe your HTTPS setup here, including the domain used and
  certificate renewal approach.

## Application
- Container runs as a non-root-friendly base image; consider adding `USER node` in the
  Dockerfile for further hardening (note as an improvement if not yet done).
- `/health` endpoint exposes no sensitive data, safe for public load balancer checks.

## Known Gaps / Future Improvements
- No WAF in front of the API (would add for production).
- No automated secret rotation for the SSH key.
- Single AZ, no failover (acceptable for a Free-Tier demo, call out as a limitation).
- Add rate limiting middleware to the Express app to mitigate abuse.
