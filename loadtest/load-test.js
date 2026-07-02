import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

const errorRate = new Rate('errors');
const latencyTrend = new Trend('latency_ms');

// Replace with your EC2 public IP or domain
const BASE_URL = __ENV.TARGET_URL || 'http://REPLACE_WITH_EC2_PUBLIC_IP';

export const options = {
  scenarios: {
    ramping_load: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '30s', target: 10 },   // ramp up to 10 users
        { duration: '1m',  target: 10 },   // hold steady
        { duration: '30s', target: 50 },   // spike to 50 users
        { duration: '1m',  target: 50 },   // hold under load
        { duration: '30s', target: 0 },    // ramp down
      ],
    },
  },
  thresholds: {
    http_req_duration: ['p(95)<800'],   // 95% of requests under 800ms
    errors: ['rate<0.05'],              // error rate under 5%
  },
};

export default function () {
  const res = http.get(`${BASE_URL}/api/data`);
  const ok = check(res, {
    'status is 200': (r) => r.status === 200,
    'body has items': (r) => JSON.parse(r.body).items !== undefined,
  });
  errorRate.add(!ok);
  latencyTrend.add(res.timings.duration);
  sleep(1);
}
