import json
import logging
import os
from concurrent.futures import ThreadPoolExecutor
from typing import Any

import boto3

logger = logging.getLogger()
logger.setLevel(os.getenv("LOG_LEVEL", "INFO"))

lambda_client = boto3.client("lambda")


class ValidationError(Exception):
    pass


def _response(status_code: int, payload: dict[str, Any]) -> dict[str, Any]:
    return {
        "statusCode": status_code,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(payload),
    }


def _required_env(key: str) -> str:
    value = os.getenv(key)
    if not value:
        raise RuntimeError(f"Missing required environment variable: {key}")
    return value


def _invoke_json(function_name: str, payload: dict[str, Any]) -> dict[str, Any]:
    response = lambda_client.invoke(
        FunctionName=function_name,
        InvocationType="RequestResponse",
        Payload=json.dumps(payload).encode("utf-8"),
    )

    if response.get("FunctionError"):
        raise RuntimeError(f"Invocation error for {function_name}: {response['FunctionError']}")

    raw_payload = response["Payload"].read().decode("utf-8")
    decoded = json.loads(raw_payload)
    if isinstance(decoded, dict) and "body" in decoded:
        return json.loads(decoded["body"])
    return decoded


def _validate(event: dict[str, Any]) -> None:
    if not isinstance(event, dict):
        raise ValidationError("event must be an object")
    lookback_days = int(event.get("lookback_days", 30))
    if lookback_days < 1 or lookback_days > 365:
        raise ValidationError("lookback_days must be between 1 and 365")


def lambda_handler(event: dict[str, Any], context: Any) -> dict[str, Any]:
    try:
        _validate(event)
        lookback_days = int(event.get("lookback_days", 30))
        search_query = event.get("search_query")

        billing_function = _required_env("BILLING_FUNCTION_NAME")
        pricing_function = _required_env("PRICING_FUNCTION_NAME")
        knowledge_base_function = _required_env("KNOWLEDGE_BASE_FUNCTION_NAME")

        with ThreadPoolExecutor(max_workers=3) as executor:
            billing_future = executor.submit(_invoke_json, billing_function, {"days": lookback_days})
            pricing_future = executor.submit(_invoke_json, pricing_function, {"lookback_days": lookback_days})
            kb_future = executor.submit(
                _invoke_json,
                knowledge_base_function,
                {"action": "search", "query": search_query or "cost optimization priorities", "maxResults": 3},
            )

            billing_payload = billing_future.result(timeout=25)
            pricing_payload = pricing_future.result(timeout=25)
            kb_payload = kb_future.result(timeout=25)

        workflow = {
            "status": "ok",
            "summary": "Compiled a multi-source FinOps workflow report from billing, pricing, and knowledge base search.",
            "inputs": {"lookback_days": lookback_days, "search_query": search_query},
            "billing": billing_payload,
            "pricing": pricing_payload,
            "knowledge_base": kb_payload,
        }
        return _response(200, workflow)
    except ValidationError as exc:
        logger.warning("Invalid workflow request", exc_info=exc)
        return _response(400, {"status": "error", "message": str(exc)})
    except Exception as exc:
        logger.exception("Workflow handler failed")
        return _response(500, {"status": "error", "message": "Workflow execution failed", "detail": str(exc)})
