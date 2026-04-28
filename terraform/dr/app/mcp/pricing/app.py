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
compute_optimizer = boto3.client("compute-optimizer")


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
        raise ValidationError("lookback_days must be an integer")

    if value < 1 or value > 365:
        raise ValidationError("lookback_days must be between 1 and 365")

    return value


def lambda_handler(event: dict[str, Any], context: Any) -> dict[str, Any]:
    try:
        lookback_days = _validate_days(_event_value(event, "lookback_days", 30))

        end_date = date.today()
        start_date = end_date - timedelta(days=lookback_days)

        service_costs = ce.get_cost_and_usage(
            TimePeriod={"Start": start_date.isoformat(), "End": end_date.isoformat()},
            Granularity="MONTHLY",
            Metrics=["UnblendedCost"],
            GroupBy=[{"Type": "DIMENSION", "Key": "SERVICE"}],
        )

        try:
            ec2_recommendations = compute_optimizer.get_ec2_instance_recommendations(maxResults=10)
        except Exception as exc:
            logger.warning("Unable to load Compute Optimizer recommendations", exc_info=exc)
            ec2_recommendations = {"error": str(exc)}

        summary = {
            "status": "ok",
            "summary": (
                f"Collected service-level cost data and up to 10 Compute Optimizer "
                f"recommendations for the last {lookback_days} days."
            ),
            "service_costs": service_costs,
            "compute_optimizer": ec2_recommendations,
        }

        return _response(200, summary)
    except ValidationError as exc:
        logger.warning("Validation error in pricing handler", exc_info=exc)
        return _response(400, {"status": "error", "message": str(exc)})
    except Exception as exc:
        logger.exception("Pricing handler failed")
        return _response(500, {"status": "error", "message": "Failed to collect pricing insights", "detail": str(exc)})
