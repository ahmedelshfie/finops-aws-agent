import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  scenarios: {
    workflow_steady_load: {
      executor: 'ramping-vus',
      startVUs: 1,
      stages: [
        { duration: '1m', target: 10 },
        { duration: '3m', target: 30 },
        { duration: '1m', target: 0 },
      ],
      gracefulRampDown: '30s',
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],
    http_req_duration: ['p(95)<1500'],
  },
};

const runtimeUrl = __ENV.RUNTIME_ENDPOINT;
const bearer = __ENV.BEARER_TOKEN;

export default function () {
  const payload = JSON.stringify({
    prompt: 'Identify cost optimization priorities for EC2 and S3',
  });

  const response = http.post(runtimeUrl, payload, {
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${bearer}`,
    },
  });

  check(response, {
    'status is 200': (r) => r.status === 200,
    'has ok status': (r) => r.body.includes('"status": "ok"') || r.body.includes('"status":"ok"'),
  });

  sleep(1);
}
