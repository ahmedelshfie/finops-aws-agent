import json
import logging
import os
from typing import Any

import boto3

logger = logging.getLogger()
logger.setLevel(os.getenv("LOG_LEVEL", "INFO"))

bedrock_agent = boto3.client("bedrock-agent")
bedrock_agent_runtime = boto3.client("bedrock-agent-runtime")


class ValidationError(Exception):
    pass


def _response(status_code: int, payload: dict[str, Any]) -> dict[str, Any]:
    return {
        "statusCode": status_code,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(payload),
    }


def _event_value(event: dict[str, Any], key: str, default: Any = None) -> Any:
    return event.get(key, default) if isinstance(event, dict) else default


def _required_env(key: str) -> str:
    value = os.getenv(key)
    if not value:
        raise RuntimeError(f"Missing required environment variable: {key}")
    return value


def _normalize_filters(raw_filters: dict[str, Any] | None) -> dict[str, Any] | None:
    if not raw_filters:
        return None

    if not isinstance(raw_filters, dict):
        raise ValidationError("filters must be an object")

    pairs = []
    for key, value in raw_filters.items():
        if isinstance(value, list):
            for item in value:
                pairs.append({"key": key, "value": item})
        else:
            pairs.append({"key": key, "value": value})

    if not pairs:
        return None

    if len(pairs) == 1:
        item = pairs[0]
        return {"equals": {"key": item["key"], "value": item["value"]}}

    return {
        "andAll": [{"equals": {"key": item["key"], "value": item["value"]}} for item in pairs]
    }


def _ingest(payload: dict[str, Any]) -> dict[str, Any]:
    knowledge_base_id = _required_env("KNOWLEDGE_BASE_ID")
    data_source_id = _required_env("KNOWLEDGE_BASE_DATA_SOURCE_ID")

    client_token = _event_value(payload, "clientToken", None)
    request: dict[str, Any] = {
        "knowledgeBaseId": knowledge_base_id,
        "dataSourceId": data_source_id,
        "description": _event_value(payload, "description", "manual-ingestion-trigger"),
    }
    if client_token:
        request["clientToken"] = str(client_token)

    logger.info("Starting ingestion job", extra={"knowledgeBaseId": knowledge_base_id, "dataSourceId": data_source_id})
    response = bedrock_agent.start_ingestion_job(**request)

    return {
        "status": "ok",
        "operation": "ingest",
        "ingestion_job": response.get("ingestionJob", {}),
    }


def _search(payload: dict[str, Any]) -> dict[str, Any]:
    knowledge_base_id = _required_env("KNOWLEDGE_BASE_ID")
    query = _event_value(payload, "query", "")
    if not isinstance(query, str) or not query.strip():
        raise ValidationError("query is required")

    max_results = int(_event_value(payload, "maxResults", 5))
    if max_results < 1 or max_results > 20:
        raise ValidationError("maxResults must be between 1 and 20")

    vector_search_configuration: dict[str, Any] = {"numberOfResults": max_results}
    normalized_filter = _normalize_filters(_event_value(payload, "filters", None))
    if normalized_filter:
        vector_search_configuration["filter"] = normalized_filter

    response = bedrock_agent_runtime.retrieve(
        knowledgeBaseId=knowledge_base_id,
        retrievalQuery={"text": query.strip()},
        retrievalConfiguration={"vectorSearchConfiguration": vector_search_configuration},
    )

    results = response.get("retrievalResults", [])
    mapped = [
        {
            "score": item.get("score"),
            "content": item.get("content", {}).get("text", ""),
            "metadata": item.get("metadata", {}),
            "location": item.get("location", {}),
        }
        for item in results
    ]

    return {
        "status": "ok",
        "operation": "search",
        "result_count": len(mapped),
        "results": mapped,
    }


def lambda_handler(event: dict[str, Any], context: Any) -> dict[str, Any]:
    try:
        action = _event_value(event, "action", "search")
        if action == "ingest":
            return _response(200, _ingest(event))
        if action == "search":
            return _response(200, _search(event))
        raise ValidationError("action must be one of: search, ingest")
    except ValidationError as exc:
        logger.warning("Validation error in knowledge base handler", exc_info=exc)
        return _response(400, {"status": "error", "message": str(exc)})
    except Exception as exc:
        logger.exception("Knowledge base handler failed")
        return _response(500, {"status": "error", "message": "Knowledge base request failed", "detail": str(exc)})
