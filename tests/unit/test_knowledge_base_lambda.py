import sys
from types import SimpleNamespace

import importlib.util
import json
from pathlib import Path

MODULE_PATH = Path(__file__).resolve().parents[2] / "terraform/prod/app/mcp/knowledge_base/app.py"
sys.modules.setdefault("boto3", SimpleNamespace(client=lambda *_args, **_kwargs: SimpleNamespace()))

spec = importlib.util.spec_from_file_location("knowledge_base_app", MODULE_PATH)
kb = importlib.util.module_from_spec(spec)
spec.loader.exec_module(kb)


class FakeRuntime:
    def retrieve(self, **kwargs):
        return {
            "retrievalResults": [
                {
                    "score": 0.89,
                    "content": {"text": "Use Savings Plans for baseline EC2 workloads."},
                    "metadata": {"category": "optimization"},
                    "location": {"s3Location": {"uri": "s3://bucket/doc1"}},
                }
            ]
        }


class FakeAgent:
    def start_ingestion_job(self, **kwargs):
        return {"ingestionJob": {"ingestionJobId": "ij-123", "status": "STARTING"}}


def test_search_success(monkeypatch):
    monkeypatch.setenv("KNOWLEDGE_BASE_ID", "kb-123")
    monkeypatch.setattr(kb, "bedrock_agent_runtime", FakeRuntime())

    response = kb.lambda_handler({"action": "search", "query": "optimize ec2", "maxResults": 3}, None)
    assert response["statusCode"] == 200
    body = json.loads(response["body"])
    assert body["status"] == "ok"
    assert body["result_count"] == 1


def test_ingest_success(monkeypatch):
    monkeypatch.setenv("KNOWLEDGE_BASE_ID", "kb-123")
    monkeypatch.setenv("KNOWLEDGE_BASE_DATA_SOURCE_ID", "ds-123")
    monkeypatch.setattr(kb, "bedrock_agent", FakeAgent())

    response = kb.lambda_handler({"action": "ingest"}, None)
    assert response["statusCode"] == 200
    body = json.loads(response["body"])
    assert body["operation"] == "ingest"


def test_search_validation_error(monkeypatch):
    monkeypatch.setenv("KNOWLEDGE_BASE_ID", "kb-123")
    response = kb.lambda_handler({"action": "search", "query": ""}, None)
    assert response["statusCode"] == 400
