import sys
from types import SimpleNamespace

import importlib.util
import json
from pathlib import Path

MODULE_PATH = Path(__file__).resolve().parents[2] / "terraform/prod/app/mcp/pricing/app.py"
sys.modules.setdefault("boto3", SimpleNamespace(client=lambda *_args, **_kwargs: SimpleNamespace()))

spec = importlib.util.spec_from_file_location("pricing_app", MODULE_PATH)
pricing = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pricing)


class FakeCE:
    def get_cost_and_usage(self, **kwargs):
        return {
            "ResultsByTime": [
                {
                    "Groups": [
                        {"Keys": ["AmazonEC2"], "Metrics": {"UnblendedCost": {"Amount": "10.0"}}}
                    ]
                }
            ]
        }


class FakeComputeOptimizer:
    def get_ec2_instance_recommendations(self, **kwargs):
        return {
            "instanceRecommendations": [
                {"instanceArn": "arn:aws:ec2...", "finding": "OVER_PROVISIONED"}
            ]
        }


def test_pricing_success(monkeypatch):
    monkeypatch.setattr(pricing, "ce", FakeCE())
    monkeypatch.setattr(pricing, "compute_optimizer", FakeComputeOptimizer())

    response = pricing.lambda_handler({"lookback_days": 14}, None)
    assert response["statusCode"] == 200
    body = json.loads(response["body"])
    assert body["status"] == "ok"
    assert "AmazonEC2" in str(body["service_costs"])
    assert "OVER_PROVISIONED" in str(body["compute_optimizer"])


def test_pricing_validation_error():
    response = pricing.lambda_handler({"lookback_days": "abc"}, None)
    assert response["statusCode"] == 400
    body = json.loads(response["body"])
    assert "must be an integer" in body["message"]
