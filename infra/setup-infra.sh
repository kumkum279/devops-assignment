#!/bin/bash
# ------------------------------------------------------------------
# Quick Free-Tier infra bootstrap using AWS CLI (no Terraform needed
# -- fastest path for a 1-day deadline). Run step-by-step, don't just
# blindly execute -- read comments and replace placeholders.
# Prereqs: aws cli v2 configured (aws configure) with an IAM user
# that has EC2/IAM/S3/ECR/CloudWatch permissions.
# ------------------------------------------------------------------
set -e

REGION="us-east-1"
PROJECT="devops-assignment"
KEY_NAME="${PROJECT}-key"
SG_NAME="${PROJECT}-sg"
BUCKET_NAME="${PROJECT}-bucket-$(date +%s)"   # must be globally unique
REPO_NAME="${PROJECT}-app"
INSTANCE_TYPE="t2.micro"   # Free Tier eligible

echo "== 1. Create S3 bucket for backups/static assets =="
aws s3api create-bucket --bucket "$BUCKET_NAME" --region "$REGION"
aws s3api put-bucket-encryption --bucket "$BUCKET_NAME" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-public-access-block --bucket "$BUCKET_NAME" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
echo "Bucket created: $BUCKET_NAME"

echo "== 2. Create ECR repo for Docker images =="
aws ecr create-repository --repository-name "$REPO_NAME" --region "$REGION" || true

echo "== 3. Create key pair (save the .pem securely, chmod 400) =="
aws ec2 create-key-pair --key-name "$KEY_NAME" --query 'KeyMaterial' --output text > "${KEY_NAME}.pem"
chmod 400 "${KEY_NAME}.pem"

echo "== 4. Create Security Group (least privilege: 22 from your IP, 80/443 public) =="
VPC_ID=$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId' --output text)
SG_ID=$(aws ec2 create-security-group --group-name "$SG_NAME" \
  --description "SG for ${PROJECT}" --vpc-id "$VPC_ID" --query 'GroupId' --output text)

MY_IP=$(curl -s https://checkip.amazonaws.com)/32
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" \
  --protocol tcp --port 22 --cidr "$MY_IP"
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" \
  --protocol tcp --port 80 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" \
  --protocol tcp --port 443 --cidr 0.0.0.0/0
echo "Security Group created: $SG_ID (SSH restricted to $MY_IP)"

echo "== 5. Create IAM role for EC2 (least privilege: ECR pull + CloudWatch + S3 read/write on our bucket only) =="
cat > trust-policy.json <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {"Service": "ec2.amazonaws.com"},
    "Action": "sts:AssumeRole"
  }]
}
EOF

aws iam create-role --role-name "${PROJECT}-ec2-role" \
  --assume-role-policy-document file://trust-policy.json

aws iam attach-role-policy --role-name "${PROJECT}-ec2-role" \
  --policy-arn arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly

aws iam attach-role-policy --role-name "${PROJECT}-ec2-role" \
  --policy-arn arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy

cat > s3-scoped-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": ["s3:GetObject","s3:PutObject","s3:ListBucket"],
    "Resource": ["arn:aws:s3:::${BUCKET_NAME}", "arn:aws:s3:::${BUCKET_NAME}/*"]
  }]
}
EOF
aws iam put-role-policy --role-name "${PROJECT}-ec2-role" \
  --policy-name "${PROJECT}-s3-scoped" --policy-document file://s3-scoped-policy.json

aws iam create-instance-profile --instance-profile-name "${PROJECT}-ec2-profile"
aws iam add-role-to-instance-profile --instance-profile-name "${PROJECT}-ec2-profile" \
  --role-name "${PROJECT}-ec2-role"

echo "== 6. Launch EC2 instance (Amazon Linux 2023, Free Tier t2.micro) =="
AMI_ID=$(aws ec2 describe-images --owners amazon \
  --filters "Name=name,Values=al2023-ami-*-x86_64" "Name=state,Values=available" \
  --query 'sort_by(Images,&CreationDate)[-1].ImageId' --output text)

sleep 10  # allow instance profile to propagate

INSTANCE_ID=$(aws ec2 run-instances \
  --image-id "$AMI_ID" \
  --instance-type "$INSTANCE_TYPE" \
  --key-name "$KEY_NAME" \
  --security-group-ids "$SG_ID" \
  --iam-instance-profile Name="${PROJECT}-ec2-profile" \
  --user-data file://user-data.sh \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=${PROJECT}}]" \
  --query 'Instances[0].InstanceId' --output text)

echo "Instance launching: $INSTANCE_ID"
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID"
PUBLIC_IP=$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)

echo "================================================"
echo "Instance ID: $INSTANCE_ID"
echo "Public IP:   $PUBLIC_IP"
echo "S3 Bucket:   $BUCKET_NAME"
echo "ECR Repo:    $REPO_NAME"
echo "SSH:         ssh -i ${KEY_NAME}.pem ec2-user@${PUBLIC_IP}"
echo "================================================"
echo "Save these values -- you'll need PUBLIC_IP, SG_ID, ECR repo URI"
echo "for GitHub Actions secrets and your report."
