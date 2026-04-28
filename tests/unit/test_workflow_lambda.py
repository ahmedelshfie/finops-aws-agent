import sys
from types import SimpleNamespace

import importlib.util
import io
import json
from pathlib import Path

MODULE_PATH = Path(__file__).resolve().parents[2] / "terraform/prod/app/mcp/workflow/app.py"
sys.modules.setdefault("boto3", SimpleNamespace(client=lambda *_args, **_kwargs: SimpleNamespace()))

spec = importlib.util.spec_from_file_location("workflow_app", MODULE_PATH)
workflow = importlib.util.module_from_spec(spec)
spec.loader.exec_module(workflow)


class FakeLambdaClient:
    def invoke(self, FunctionName, InvocationType, Payload):
        payload = json.loads(Payload.decode("utf-8"))
        if "billing" in FunctionName:
            body = {"status": "ok", "summary": f"billing {payload['days']}"}
        elif "pricing" in FunctionName:
            body = {"status": "ok", "summary": f"pricing {payload['lookback_days']}"}
        else:
            body = {"status": "ok", "operation": "search", "results": []}
        return {"Payload": io.BytesIO(json.dumps({"body": json.dumps(body)}).encode("utf-8"))}


def test_workflow_success(monkeypatch):
    monkeypatch.setenv("BILLING_FUNCTION_NAME", "billing-mcp")
    monkeypatch.setenv("PRICING_FUNCTION_NAME", "pricing-mcp")
    monkeypatch.setenv("KNOWLEDGE_BASE_FUNCTION_NAME", "knowledge-base-mcp")
    monkeypatch.setattr(workflow, "lambda_client", FakeLambdaClient())

    response = workflow.lambda_handler({"lookback_days": 14, "search_query": "s3 lifecycle"}, None)
    assert response["statusCode"] == 200
    body = json.loads(response["body"])
    assert body["status"] == "ok"
    assert "billing" in body
    assert "knowledge_base" in body


def test_workflow_validation_error():
    response = workflow.lambda_handler({"lookback_days": 400}, None)
    assert response["statusCode"] == 400
