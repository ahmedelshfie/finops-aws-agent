import json
import os
from typing import Any

import boto3
from bedrock_agentcore.runtime import BedrockAgentCoreApp

app = BedrockAgentCoreApp()


def _extract_text(response: dict[str, Any]) -> str:
    output = response.get("output", {})
    message = output.get("message", {})
    content = message.get("content", [])
    texts = [item.get("text", "") for item in content if isinstance(item, dict) and item.get("text")]
    return "\n".join(texts).strip() or json.dumps(response)


@app.entrypoint
def invoke(payload: dict[str, Any]) -> dict[str, Any]:
    prompt = payload.get("prompt") or payload.get("input") or "Provide a concise FinOps summary for this environment."
    system_prompt = os.getenv(
        "SYSTEM_PROMPT",
        "You are a FinOps assistant. Help users understand cost, budget, and optimization posture."
    )
    region = os.getenv("AWS_REGION") or os.getenv("AWS_DEFAULT_REGION")
    model_id = os.environ["BEDROCK_MODEL_ID"]
    bedrock = boto3.client("bedrock-runtime", region_name=region)

    try:
        response = bedrock.converse(
            modelId=model_id,
            system=[{"text": system_prompt}],
            messages=[{"role": "user", "content": [{"text": prompt}]}],
        )
        return {
            "status": "ok",
            "environment": os.getenv("ENVIRONMENT", "unknown"),
            "memory_arn": os.getenv("AGENT_MEMORY_ARN", ""),
            "response": _extract_text(response),
        }
    except Exception as exc:
        return {
            "status": "error",
            "environment": os.getenv("ENVIRONMENT", "unknown"),
            "message": str(exc),
        }


if __name__ == "__main__":
    app.run()
