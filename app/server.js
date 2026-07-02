const express = require('express');
const os = require('os');
const app = express();
const PORT = process.env.PORT || 3000;

app.use(express.json());

// simple in-memory request counter for observability
let requestCount = 0;
app.use((req, res, next) => {
  requestCount++;
  next();
});

// Root
app.get('/', (req, res) => {
  res.json({
    message: 'DevOps Assignment Sample API',
    host: os.hostname(),
    time: new Date().toISOString()
  });
});

// Health check - used by ALB/EC2 status checks and monitoring
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok', uptime: process.uptime() });
});

// Sample data endpoint - what load tests will hit
app.get('/api/data', (req, res) => {
  // simulate small variable workload so latency graphs look realistic
  const items = Array.from({ length: 20 }, (_, i) => ({
    id: i,
    value: Math.random() * 100
  }));
  res.json({ count: items.length, items });
});

// Basic metrics endpoint (useful for CloudWatch custom metric scraping or just demo)
app.get('/metrics', (req, res) => {
  res.json({
    requestCount,
    memoryUsageMB: process.memoryUsage().rss / 1024 / 1024,
    uptimeSeconds: process.uptime()
  });
});

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
