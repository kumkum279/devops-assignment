#!/bin/bash
# Run after EC2 instance is up. Replace INSTANCE_ID first.
set -e
INSTANCE_ID="i-REPLACE_ME"
REGION="us-east-1"
ALARM_EMAIL="you@example.com"   # for SNS notification

echo "== Create SNS topic for alarm notifications =="
TOPIC_ARN=$(aws sns create-topic --name devops-assignment-alarms --query 'TopicArn' --output text)
aws sns subscribe --topic-arn "$TOPIC_ARN" --protocol email --notification-endpoint "$ALARM_EMAIL"
echo "Check your email to confirm the SNS subscription."

echo "== Create CloudWatch Dashboard =="
sed "s/REPLACE_WITH_INSTANCE_ID/$INSTANCE_ID/g" dashboard.json > dashboard-final.json
aws cloudwatch put-dashboard --dashboard-name "DevOpsAssignmentDashboard" \
  --dashboard-body file://dashboard-final.json

echo "== Create Alarms =="
aws cloudwatch put-metric-alarm \
  --alarm-name "HighCPUUtilization" \
  --metric-name CPUUtilization --namespace AWS/EC2 \
  --statistic Average --period 60 --evaluation-periods 2 \
  --threshold 70 --comparison-operator GreaterThanThreshold \
  --dimensions Name=InstanceId,Value="$INSTANCE_ID" \
  --alarm-actions "$TOPIC_ARN"

aws cloudwatch put-metric-alarm \
  --alarm-name "HighMemoryUsage" \
  --metric-name mem_used_percent --namespace DevOpsAssignment \
  --statistic Average --period 60 --evaluation-periods 2 \
  --threshold 80 --comparison-operator GreaterThanThreshold \
  --alarm-actions "$TOPIC_ARN"

aws cloudwatch put-metric-alarm \
  --alarm-name "StatusCheckFailed" \
  --metric-name StatusCheckFailed --namespace AWS/EC2 \
  --statistic Maximum --period 60 --evaluation-periods 2 \
  --threshold 1 --comparison-operator GreaterThanOrEqualToThreshold \
  --dimensions Name=InstanceId,Value="$INSTANCE_ID" \
  --alarm-actions "$TOPIC_ARN"

echo "Dashboard + 3 alarms created. Take screenshots of the Dashboard and Alarms console pages for your submission."
