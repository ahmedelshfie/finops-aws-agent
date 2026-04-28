import sys
from types import SimpleNamespace

import importlib.util
import json
from pathlib import Path

MODULE_PATH = Path(__file__).resolve().parents[2] / "terraform/prod/app/mcp/billing/app.py"
sys.modules.setdefault("boto3", SimpleNamespace(client=lambda *_args, **_kwargs: SimpleNamespace()))

spec = importlib.util.spec_from_file_location("billing_app", MODULE_PATH)
billing = importlib.util.module_from_spec(spec)
spec.loader.exec_module(billing)


class FakeSTS:
    def get_caller_identity(self):
        return {"Account": "123456789012"}


class FakeCE:
    def get_cost_and_usage(self, **kwargs):
        return {
            "ResultsByTime": [
                {
                    "Total": {
                        "UnblendedCost": {
                            "Amount": "150.50",
                            "Unit": "USD"
                        }
                    }
                }
            ]
        }


class FakeBudgets:
    class exceptions:
        NotFoundException = Exception

    def describe_budget(self, AccountId, BudgetName):
        if BudgetName == "missing-budget":
            raise self.exceptions.NotFoundException()
        return {"Budget": {"BudgetName": BudgetName, "BudgetLimit": {"Amount": "1000", "Unit": "USD"}}}


def test_billing_success(monkeypatch):
    monkeypatch.setenv("DEFAULT_BUDGET_NAME", "my-budget")
    monkeypatch.setattr(billing, "sts", FakeSTS())
    monkeypatch.setattr(billing, "ce", FakeCE())
    monkeypatch.setattr(billing, "budgets", FakeBudgets())

    response = billing.lambda_handler({"days": 14}, None)
    assert response["statusCode"] == 200
    body = json.loads(response["body"])
    assert body["status"] == "ok"
    assert "150.50 USD" in body["summary"]


def test_billing_validation_error():
    response = billing.lambda_handler({"days": 500}, None)
    assert response["statusCode"] == 400
    body = json.loads(response["body"])
    assert "between 1 and 365" in body["message"]
