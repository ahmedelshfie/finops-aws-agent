import json
import logging
import os
from datetime import date, timedelta
from decimal import Decimal
from typing import Any

import boto3

logger = logging.getLogger()
logger.setLevel(os.getenv("LOG_LEVEL", "INFO"))

ce = boto3.client("ce")
budgets = boto3.client("budgets")
sts = boto3.client("sts")


class ValidationError(Exception):
    pass


def _decimal_default(obj: Any) -> float:
    if isinstance(obj, Decimal):
        return float(obj)
    raise TypeError(f"Object of type {type(obj).__name__} is not JSON serializable")


def _event_value(event: dict[str, Any], key: str, default: Any = None) -> Any:
    return event.get(key, default) if isinstance(event, dict) else default


def _response(status_code: int, payload: dict[str, Any]) -> dict[str, Any]:
    return {
        "statusCode": status_code,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(payload, default=_decimal_default),
    }


def _validate_days(days: Any) -> int:
    try:
        value = int(days)
    except (TypeError, ValueError):
        raise ValidationError("days must be an integer")

    if value < 1 or value > 365:
        raise ValidationError("days must be between 1 and 365")

    return value


def lambda_handler(event: dict[str, Any], context: Any) -> dict[str, Any]:
    try:
        lookback_days = _validate_days(_event_value(event, "days", 30))
        budget_name = os.getenv("DEFAULT_BUDGET_NAME")
        account_id = sts.get_caller_identity()["Account"]

        end_date = date.today()
        start_date = end_date - timedelta(days=lookback_days)

        cost_data = ce.get_cost_and_usage(
            TimePeriod={"Start": start_date.isoformat(), "End": end_date.isoformat()},
            Granularity="MONTHLY",
            Metrics=["UnblendedCost"],
        )

        budget_summary = None
        if budget_name:
            try:
                budget_summary = budgets.describe_budget(AccountId=account_id, BudgetName=budget_name)["Budget"]
            except budgets.exceptions.NotFoundException:
                logger.warning("Configured budget not found", extra={"budget_name": budget_name})
                budget_summary = {"BudgetName": budget_name, "Status": "NOT_FOUND"}

        results_by_time = cost_data.get("ResultsByTime", [])
        if not results_by_time:
            return _response(200, {
                "status": "ok",
                "summary": f"No cost data available for the last {lookback_days} days.",
                "cost_and_usage": cost_data,
                "budget": budget_summary,
            })

        amount = results_by_time[0]["Total"]["UnblendedCost"]["Amount"]
        unit = results_by_time[0]["Total"]["UnblendedCost"]["Unit"]

        payload = {
            "status": "ok",
            "summary": f"Unblended cost for the last {lookback_days} days is {amount} {unit}.",
            "cost_and_usage": cost_data,
            "budget": budget_summary,
        }
        return _response(200, payload)
    except ValidationError as exc:
        logger.warning("Validation error in billing handler", exc_info=exc)
        return _response(400, {"status": "error", "message": str(exc)})
    except Exception as exc:
        logger.exception("Billing handler failed")
        return _response(500, {"status": "error", "message": "Failed to collect billing insights", "detail": str(exc)})
