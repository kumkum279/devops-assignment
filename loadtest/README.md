# Load Testing Guide

## 1. Install k6
```bash
# macOS
brew install k6
# Debian/Ubuntu
sudo gpg -k
sudo gpg --no-default-keyring --keyring /usr/share/keyrings/k6-archive-keyring.gpg --keyserver hkp://keyserver.ubuntu.com:80 --recv-keys C5AD17C747E3415A3642D57D77C6C491D6AC1D69
echo "deb [signed-by=/usr/share/keyrings/k6-archive-keyring.gpg] https://dl.k6.io/deb stable main" | sudo tee /etc/apt/sources.list.d/k6.list
sudo apt-get update && sudo apt-get install k6
```

## 2. Run the test against your EC2 public IP
```bash
TARGET_URL=http://<EC2_PUBLIC_IP> k6 run load-test.js --out json=results.json
```

## 3. Generate an HTML report (for your submission graphs)
```bash
# Using k6-reporter (simplest option)
k6 run load-test.js --out json=results.json
npx k6-html-reporter --input results.json --output report.html
```
Alternative: import `results.json` into a quick Python/matplotlib script or a Google Sheet
to chart latency over time, throughput (req/s), and error rate.

## 4. What to capture for the report
- **Response time**: avg, p95, p99 (k6 prints these automatically in the summary)
- **Throughput**: requests/sec (`http_reqs` metric)
- **Error rate**: `errors` custom metric + `http_req_failed`
- **CPU/Memory**: pull from the CloudWatch dashboard for the same time window as the test
- **Bottleneck analysis**: correlate CPU spikes / memory growth with the 50-VU spike stage;
  note if t2.micro CPU credits ran out (common Free Tier bottleneck — check `CPUCreditBalance`
  metric in CloudWatch)

## 5. Suggested optimizations to write up
- Enable gzip compression on Express responses
- Add a reverse proxy/cache (nginx) in front of the app
- Move to `t3.micro` or add an Auto Scaling Group if CPU credits are the bottleneck
- Add connection keep-alive tuning
- Consider a CloudFront distribution in front of static assets in S3
