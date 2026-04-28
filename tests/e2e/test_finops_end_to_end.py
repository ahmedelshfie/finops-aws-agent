import base64
import json
import os
import urllib.error
import urllib.parse
import urllib.request

import pytest

RUNTIME_ENDPOINT = os.getenv("E2E_RUNTIME_ENDPOINT")
TOKEN_ENDPOINT = os.getenv("E2E_COGNITO_TOKEN_ENDPOINT")
CLIENT_ID = os.getenv("E2E_CLIENT_ID")
CLIENT_SECRET = os.getenv("E2E_CLIENT_SECRET")
SCOPE = os.getenv("E2E_SCOPE", "openid")

pytestmark = pytest.mark.skipif(
    not all([RUNTIME_ENDPOINT, TOKEN_ENDPOINT, CLIENT_ID, CLIENT_SECRET]),
    reason="E2E environment variables are not configured",
)


def _post(url: str, body: dict, headers: dict[str, str], timeout: int = 20):
    data = urllib.parse.urlencode(body).encode("utf-8") if headers.get("Content-Type") == "application/x-www-form-urlencoded" else json.dumps(body).encode("utf-8")
    request = urllib.request.Request(url, data=data, headers=headers, method="POST")
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            return response.status, response.read().decode("utf-8")
    except urllib.error.HTTPError as exc:
        return exc.code, exc.read().decode("utf-8")


def _access_token() -> str:
    auth = base64.b64encode(f"{CLIENT_ID}:{CLIENT_SECRET}".encode("utf-8")).decode("utf-8")
    status, body = _post(
        TOKEN_ENDPOINT,
        {"grant_type": "client_credentials", "scope": SCOPE},
        {
            "Content-Type": "application/x-www-form-urlencoded",
            "Authorization": f"Basic {auth}",
        },
    )
    assert status == 200
    return json.loads(body)["access_token"]


def test_auth_flow_and_runtime_invocation():
    token = _access_token()
    status, _ = _post(
        RUNTIME_ENDPOINT,
        {"prompt": "Give me a short FinOps summary."},
        {"Content-Type": "application/json", "Authorization": f"Bearer {token}"},
        timeout=30,
    )
    assert status < 500


