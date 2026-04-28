# 🤖 FinOps AgentCore Platform — AWS Architecture

[![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)](LICENSE)
![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?style=flat-square&logo=amazonaws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-≥1.8.0-623CE4?style=flat-square&logo=terraform)
![Python](https://img.shields.io/badge/Python-3.12-3776AB?style=flat-square&logo=python)
![Bedrock](https://img.shields.io/badge/Amazon_Bedrock-AgentCore-FF9900?style=flat-square&logo=amazonaws)
![AWS Provider](https://img.shields.io/badge/AWS_Provider-~>6.41-623CE4?style=flat-square&logo=terraform)

---

## 📌 Overview

Enterprise-grade **FinOps AI Agent** platform deployed on AWS with:

- **Amazon Bedrock AgentCore** runtime powering a Claude Sonnet 4.5 conversational agent
- **MCP (Model Context Protocol) Gateway** wiring four specialised Lambda tools to the agent
- **Multi-region architecture** — Production (Primary) + Disaster Recovery (Standby) stacks
- **Route 53 DNS failover** with health checks for automated regional switchover
- **Fully automated infrastructure** using Terraform ≥ 1.8 (modular, multi-stack layout)
- **Cognito-based auth** with JWT gateway authorisation and IAM Identity Pool for STS credentials

---

## 🏗️ Architecture

### 🔹 High-Level Design (HLD)
![HLD-PROD](./HLD-PROD.png)

---

### 🔹 Low-Level Design — Production
![LLD-PROD](./LLD-PROD.png)

---

### 🔹 Production + Disaster Recovery
![LLD-PROD-DR](./PROD-DR.png)

---

## 📁 Repository Layout

```
FinOps/
├── terraform/
│   ├── prod/                        # Production stack (Primary Region)
│   │   ├── main.tf                  # Calls finops_agentcore_env module
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   ├── providers.tf
│   │   ├── versions.tf
│   │   ├── backend.tf.example
│   │   └── app/
│   │       ├── runtime/
│   │       │   └── main.py          # AgentCore Runtime entrypoint (Strands / Bedrock Converse)
│   │       └── mcp/
│   │           ├── billing/         # Billing MCP Lambda (Cost Explorer + Budgets)
│   │           ├── pricing/         # Pricing MCP Lambda (Cost Explorer + Compute Optimizer)
│   │           ├── knowledge_base/  # Knowledge Base MCP Lambda (Bedrock KB ingest + search)
│   │           └── workflow/        # Workflow MCP Lambda (parallel orchestrator)
│   │
│   ├── dr/                          # Disaster Recovery stack (Secondary Region)
│   │   ├── main.tf                  # Mirrors prod — calls same module with environment=dr
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   ├── providers.tf
│   │   ├── versions.tf
│   │   ├── backend.tf.example
│   │   └── app/                     # DR copies of runtime + MCP Lambda source
│   │
│   ├── global/                      # Global resources (Route 53 failover DNS)
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   ├── providers.tf
│   │   ├── versions.tf
│   │   └── backend.tf.example
│   │
│   └── modules/
│       ├── finops_agentcore_env/    # Core reusable module (prod & dr share this)
│       │   ├── agentcore.tf         # AgentCore Runtime, Gateway, Memory, WorkloadIdentity
│       │   ├── amplify.tf           # AWS Amplify (React/Next.js frontend)
│       │   ├── cognito.tf           # Cognito User Pool, Identity Pool, Clients, Secrets
│       │   ├── locals.tf            # name_prefix, runtime_name_safe, tags
│       │   ├── main.tf              # data sources, random_id/string
│       │   ├── mcp.tf               # 4× Lambda MCPs, IAM, CW Log Groups, Budgets, Alarms
│       │   ├── outputs.tf
│       │   ├── shared_controls.tf   # KMS, S3 CloudTrail bucket, CloudTrail, SNS Alerts
│       │   ├── variables.tf
│       │   └── versions.tf
│       │
│       └── route53_failover/        # Route 53 health-check + failover CNAME module
│           ├── main.tf
│           ├── variables.tf
│           ├── outputs.tf
│           └── versions.tf
│
├── frontend/                        # Vite + React + TypeScript SPA (deployed via Amplify)
│   ├── index.html                   # HTML entry point
│   ├── vite.config.ts               # Vite build config (output: dist/)
│   ├── package.json                 # Dependencies: react 18, vite 5, typescript 5
│   ├── tsconfig.json
│   ├── tsconfig.node.json
│   ├── .env.example                 # Template — copy to .env.local, fill from Terraform outputs
│   └── src/
│       ├── main.tsx                 # React entry point (AuthProvider > ProtectedRoute > Dashboard)
│       ├── auth/
│       │   ├── AuthProvider.tsx     # React Context: isAuthenticated, login, logout, refresh
│       │   └── cognitoAuth.ts       # PKCE OAuth2 flow: signIn, callback, refresh, signOut
│       ├── config/
│       │   └── env.ts               # Typed VITE_ env var access + cognitoConfig + agentRuntimeEndpointArn
│       ├── pages/
│       │   └── Dashboard.tsx        # Main authenticated view (stub — extend with MCP calls)
│       └── routes/
│           └── ProtectedRoute.tsx   # Auth guard: loading → sign-in prompt → children
├── tests/
├── HLD-PROD.png
├── LLD-PROD.png
└── LLD-PROD-DR.png
```

---

## 🌍 Environments

| Stack | Terraform Folder | AWS Region | Role |
|-------|-----------------|------------|------|
| **Production** | `terraform/prod/` | Configurable via `aws_region` tfvar | Primary — actively serves traffic |
| **Disaster Recovery** | `terraform/dr/` | Configurable via `aws_region` tfvar | Standby — receives failover traffic |
| **Global** | `terraform/global/` | `us-east-1` (default) | Route 53 DNS failover between PROD & DR |

---

## ⚙️ Tech Stack

### ☁️ Cloud & Infrastructure
| Service | Purpose |
|---------|---------|
| **Amazon Bedrock AgentCore** | Managed AI Runtime + MCP Gateway |
| **Amazon Bedrock** (Claude Sonnet 4.5) | Foundation model for agent inference |
| **AWS Lambda** (Python 3.12) | MCP tool handlers (billing, pricing, KB, workflow) |
| **AWS Amplify** | React/Next.js frontend hosting |
| **Amazon Cognito** | User Pool (OIDC/JWT), Identity Pool (STS), M2M client |
| **AWS Secrets Manager** | Gateway client credentials |
| **AWS KMS** | Envelope encryption for S3, Lambda, Logs, SNS, Secrets |
| **Amazon S3** | Runtime ZIP artifacts, CloudTrail logs |
| **AWS CloudTrail** | Multi-region management event audit trail |
| **Amazon Route 53** | DNS failover routing with HTTPS health checks |
| **AWS Budgets** | Monthly spend budget + alert thresholds |
| **AWS Cost Explorer** | Historical and forecast cost data |
| **AWS Compute Optimizer** | EC2 rightsizing recommendations |
| **Amazon CloudWatch** | Log groups (90-day CloudTrail, 30-day Lambda), metric alarms |
| **Amazon SNS** | Alarm notification emails |
| **AWS X-Ray** | Lambda active tracing |
| **Terraform** (≥ 1.8) | IaC — AWS Provider `~> 6.41` |

### 🧠 Agent Runtime
- **Strands Framework** (`bedrock_agentcore.runtime.BedrockAgentCoreApp`) — entrypoint at `app/runtime/main.py`
- Calls Bedrock `Converse` API with a configurable system prompt and model ID
- Reads gateway OAuth2 credentials from Secrets Manager at runtime

### 🛠️ MCP Lambda Tools

| Lambda | Source | AWS APIs Used |
|--------|--------|---------------|
| **Billing MCP** | `app/mcp/billing/app.py` | `ce:GetCostAndUsage`, `budgets:DescribeBudget` |
| **Pricing MCP** | `app/mcp/pricing/app.py` | `ce:GetCostAndUsage` (by SERVICE), `compute-optimizer:GetEC2InstanceRecommendations` |
| **Knowledge Base MCP** | `app/mcp/knowledge_base/app.py` | `bedrock-agent:StartIngestionJob`, `bedrock-agent-runtime:Retrieve` |
| **Workflow MCP** | `app/mcp/workflow/app.py` | Invokes Billing + Pricing + KB Lambdas in parallel via `ThreadPoolExecutor` |

### 🔐 Security Controls
| Control | Implementation |
|---------|---------------|
| KMS encryption | All S3 buckets, Lambda env vars, CW Log Groups, SNS, Secrets Manager |
| S3 public access block | `block_public_acls`, `block_public_policy`, `restrict_public_buckets` on all buckets |
| S3 versioning | Enabled on runtime artifact and CloudTrail buckets |
| Cognito password policy | Min 12 chars, upper/lower/number/symbol required |
| Cognito advanced security | `ENFORCED` mode |
| Cognito MFA | TOTP `OPTIONAL` (admin-configurable) |
| Cognito deletion protection | `ACTIVE` — prevents accidental pool destruction |
| JWT authorisation | Custom JWT on both Gateway and Runtime (Cognito discovery URL) |
| IAM least-privilege | Separate roles for Gateway, Runtime, Lambda, CloudTrail, Cognito |
| Termination protection | `prevent_destroy` lifecycle on KMS, CloudTrail, Cognito User Pool, Runtime |
| CloudTrail | Multi-region, log file validation enabled |

---

## 🔄 Disaster Recovery Strategy

| Component | DR Approach |
|-----------|-------------|
| **DNS** | Route 53 CNAME failover — primary health check triggers automatic switchover to DR FQDN |
| **AgentCore Runtime** | Full standby stack in DR region (same module, `environment = "dr"`) |
| **MCP Lambdas** | Deployed identically in DR region |
| **Cognito** | Independent DR User Pool + Identity Pool |
| **Amplify** | Separate DR Amplify app pointing at DR Cognito + Runtime |
| **KMS / Secrets** | Independent DR KMS key and Secrets Manager secret |
| **S3 Artifacts** | Independent DR bucket (deployment pipeline must upload to both regions) |

---

## 💰 Cost Optimisation

- **AWS Budgets** monthly cost budget with configurable USD limit
- **Compute Optimizer** recommendations surfaced via Pricing MCP
- **Cost Explorer** historical spend and service-level breakdown via Billing MCP
- **Lambda concurrency limits** (`lambda_reserved_concurrency` variable, default `-1`)
- **Cost allocation tagging** — mandatory `Owner`, `CostCenter`, `Application` tags enforced via variable validation
- **CloudWatch log retention** — 90 days CloudTrail, 30 days Lambda (configurable)

### 🧮 Infracost Baseline Estimation

> [!WARNING]
> **Important Note on Cost Estimation:** Many core resources in this architecture (such as Amazon Bedrock AgentCore, Cognito, and Amplify) are **not supported yet** by Infracost and are completely skipped in the estimation. The baseline cost below primarily represents the static infrastructure (KMS, Route 53, CloudWatch Alarms) and does not reflect the total run-rate of the GenAI usage or traffic-based scaling.

<details>
<summary>Click to view Infracost Breakdown</summary>

```text
Project: dr
Module path: dr

 Name                                                                           Monthly Qty  Unit                        Monthly Cost

 module.dr.aws_kms_key.this
 ├─ Customer master key                                                                   1  months                             $1.00
 ├─ Requests                                                            Monthly cost depends on usage: $0.03 per 10k requests
 ├─ ECC GenerateDataKeyPair requests                                    Monthly cost depends on usage: $0.10 per 10k requests
 └─ RSA GenerateDataKeyPair requests                                    Monthly cost depends on usage: $0.10 per 10k requests

 module.dr.aws_secretsmanager_secret.gateway_client
 ├─ Secret                                                                                1  months                             $0.40
 └─ API requests                                                        Monthly cost depends on usage: $0.05 per 10k requests

 module.dr.aws_cloudwatch_metric_alarm.lambda_errors["billing"]
 └─ Standard resolution                                                                   1  alarm metrics                      $0.10

 module.dr.aws_cloudwatch_metric_alarm.lambda_errors["knowledge_base"]
 └─ Standard resolution                                                                   1  alarm metrics                      $0.10

 module.dr.aws_cloudwatch_metric_alarm.lambda_errors["pricing"]
 └─ Standard resolution                                                                   1  alarm metrics                      $0.10

 module.dr.aws_cloudwatch_metric_alarm.lambda_errors["workflow"]
 └─ Standard resolution                                                                   1  alarm metrics                      $0.10

 module.dr.aws_cloudtrail.this
 ├─ Management events (additional copies)                               Monthly cost depends on usage: $2.00 per 100k events
 └─ Data events                                                         Monthly cost depends on usage: $0.10 per 100k events

 module.dr.aws_cloudwatch_log_group.billing_mcp
 ├─ Data ingested                                                       Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                    Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                       Monthly cost depends on usage: $0.005 per GB

 module.dr.aws_cloudwatch_log_group.cloudtrail
 ├─ Data ingested                                                       Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                    Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                       Monthly cost depends on usage: $0.005 per GB

 module.dr.aws_cloudwatch_log_group.knowledge_base_mcp
 ├─ Data ingested                                                       Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                    Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                       Monthly cost depends on usage: $0.005 per GB

 module.dr.aws_cloudwatch_log_group.pricing_mcp
 ├─ Data ingested                                                       Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                    Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                       Monthly cost depends on usage: $0.005 per GB

 module.dr.aws_cloudwatch_log_group.workflow_mcp
 ├─ Data ingested                                                       Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                    Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                       Monthly cost depends on usage: $0.005 per GB

 module.dr.aws_lambda_function.billing_mcp
 ├─ Requests                                                            Monthly cost depends on usage: $0.20 per 1M requests
 ├─ Ephemeral storage                                                   Monthly cost depends on usage: $0.0000000309 per GB-seconds
 └─ Duration (first 6B)                                                 Monthly cost depends on usage: $0.0000166667 per GB-seconds

 module.dr.aws_lambda_function.knowledge_base_mcp
 ├─ Requests                                                            Monthly cost depends on usage: $0.20 per 1M requests
 ├─ Ephemeral storage                                                   Monthly cost depends on usage: $0.0000000309 per GB-seconds
 └─ Duration (first 6B)                                                 Monthly cost depends on usage: $0.0000166667 per GB-seconds

 module.dr.aws_lambda_function.pricing_mcp
 ├─ Requests                                                            Monthly cost depends on usage: $0.20 per 1M requests
 ├─ Ephemeral storage                                                   Monthly cost depends on usage: $0.0000000309 per GB-seconds
 └─ Duration (first 6B)                                                 Monthly cost depends on usage: $0.0000166667 per GB-seconds

 module.dr.aws_lambda_function.workflow_mcp
 ├─ Requests                                                            Monthly cost depends on usage: $0.20 per 1M requests
 ├─ Ephemeral storage                                                   Monthly cost depends on usage: $0.0000000309 per GB-seconds
 └─ Duration (first 6B)                                                 Monthly cost depends on usage: $0.0000166667 per GB-seconds

 module.dr.aws_s3_bucket.cloudtrail
 └─ Standard
    ├─ Storage                                                          Monthly cost depends on usage: $0.023 per GB
    ├─ PUT, COPY, POST, LIST requests                                   Monthly cost depends on usage: $0.005 per 1k requests
    ├─ GET, SELECT, and all other requests                              Monthly cost depends on usage: $0.0004 per 1k requests
    ├─ Select data scanned                                              Monthly cost depends on usage: $0.002 per GB
    └─ Select data returned                                             Monthly cost depends on usage: $0.0007 per GB

 module.dr.aws_s3_bucket.runtime_artifacts
 └─ Standard
    ├─ Storage                                                          Monthly cost depends on usage: $0.023 per GB
    ├─ PUT, COPY, POST, LIST requests                                   Monthly cost depends on usage: $0.005 per 1k requests
    ├─ GET, SELECT, and all other requests                              Monthly cost depends on usage: $0.0004 per 1k requests
    ├─ Select data scanned                                              Monthly cost depends on usage: $0.002 per GB
    └─ Select data returned                                             Monthly cost depends on usage: $0.0007 per GB

 Project total                                                                                                                  $1.80

──────────────────────────────────
Project: global
Module path: global

 Name                                                           Monthly Qty  Unit                  Monthly Cost

 module.route53_failover.aws_route53_health_check.primary
 ├─ Health check                                                          1  months                       $0.50
 └─ Optional features                                                     1  months                       $1.00

 module.route53_failover.aws_route53_record.primary
 ├─ Standard queries (first 1B)                            Monthly cost depends on usage: $0.40 per 1M queries
 ├─ Latency based routing queries (first 1B)               Monthly cost depends on usage: $0.60 per 1M queries
 └─ Geo DNS queries (first 1B)                             Monthly cost depends on usage: $0.70 per 1M queries

 module.route53_failover.aws_route53_record.secondary
 ├─ Standard queries (first 1B)                            Monthly cost depends on usage: $0.40 per 1M queries
 ├─ Latency based routing queries (first 1B)               Monthly cost depends on usage: $0.60 per 1M queries
 └─ Geo DNS queries (first 1B)                             Monthly cost depends on usage: $0.70 per 1M queries

 Project total                                                                                            $1.50

──────────────────────────────────
Project: prod
Module path: prod

 Name                                                                             Monthly Qty  Unit                        Monthly Cost

 module.prod.aws_kms_key.this
 ├─ Customer master key                                                                     1  months                             $1.00
 ├─ Requests                                                              Monthly cost depends on usage: $0.03 per 10k requests
 ├─ ECC GenerateDataKeyPair requests                                      Monthly cost depends on usage: $0.10 per 10k requests
 └─ RSA GenerateDataKeyPair requests                                      Monthly cost depends on usage: $0.10 per 10k requests

 module.prod.aws_secretsmanager_secret.gateway_client
 ├─ Secret                                                                                  1  months                             $0.40
 └─ API requests                                                          Monthly cost depends on usage: $0.05 per 10k requests

 module.prod.aws_cloudwatch_metric_alarm.lambda_errors["billing"]
 └─ Standard resolution                                                                     1  alarm metrics                      $0.10

 module.prod.aws_cloudwatch_metric_alarm.lambda_errors["knowledge_base"]
 └─ Standard resolution                                                                     1  alarm metrics                      $0.10

 module.prod.aws_cloudwatch_metric_alarm.lambda_errors["pricing"]
 └─ Standard resolution                                                                     1  alarm metrics                      $0.10

 module.prod.aws_cloudwatch_metric_alarm.lambda_errors["workflow"]
 └─ Standard resolution                                                                     1  alarm metrics                      $0.10

 module.prod.aws_cloudtrail.this
 ├─ Management events (additional copies)                                 Monthly cost depends on usage: $2.00 per 100k events
 └─ Data events                                                           Monthly cost depends on usage: $0.10 per 100k events

 module.prod.aws_cloudwatch_log_group.billing_mcp
 ├─ Data ingested                                                         Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                      Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                         Monthly cost depends on usage: $0.005 per GB

 module.prod.aws_cloudwatch_log_group.cloudtrail
 ├─ Data ingested                                                         Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                      Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                         Monthly cost depends on usage: $0.005 per GB

 module.prod.aws_cloudwatch_log_group.knowledge_base_mcp
 ├─ Data ingested                                                         Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                      Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                         Monthly cost depends on usage: $0.005 per GB

 module.prod.aws_cloudwatch_log_group.pricing_mcp
 ├─ Data ingested                                                         Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                      Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                         Monthly cost depends on usage: $0.005 per GB

 module.prod.aws_cloudwatch_log_group.workflow_mcp
 ├─ Data ingested                                                         Monthly cost depends on usage: $0.50 per GB
 ├─ Archival Storage                                                      Monthly cost depends on usage: $0.03 per GB
 └─ Insights queries data scanned                                         Monthly cost depends on usage: $0.005 per GB

 module.prod.aws_lambda_function.billing_mcp
 ├─ Requests                                                              Monthly cost depends on usage: $0.20 per 1M requests
 ├─ Ephemeral storage                                                     Monthly cost depends on usage: $0.0000000309 per GB-seconds
 └─ Duration (first 6B)                                                   Monthly cost depends on usage: $0.0000166667 per GB-seconds

 module.prod.aws_lambda_function.knowledge_base_mcp
 ├─ Requests                                                              Monthly cost depends on usage: $0.20 per 1M requests
 ├─ Ephemeral storage                                                     Monthly cost depends on usage: $0.0000000309 per GB-seconds
 └─ Duration (first 6B)                                                   Monthly cost depends on usage: $0.0000166667 per GB-seconds

 module.prod.aws_lambda_function.pricing_mcp
 ├─ Requests                                                              Monthly cost depends on usage: $0.20 per 1M requests
 ├─ Ephemeral storage                                                     Monthly cost depends on usage: $0.0000000309 per GB-seconds
 └─ Duration (first 6B)                                                   Monthly cost depends on usage: $0.0000166667 per GB-seconds

 module.prod.aws_lambda_function.workflow_mcp
 ├─ Requests                                                              Monthly cost depends on usage: $0.20 per 1M requests
 ├─ Ephemeral storage                                                     Monthly cost depends on usage: $0.0000000309 per GB-seconds
 └─ Duration (first 6B)                                                   Monthly cost depends on usage: $0.0000166667 per GB-seconds

 module.prod.aws_s3_bucket.cloudtrail
 └─ Standard
    ├─ Storage                                                            Monthly cost depends on usage: $0.023 per GB
    ├─ PUT, COPY, POST, LIST requests                                     Monthly cost depends on usage: $0.005 per 1k requests
    ├─ GET, SELECT, and all other requests                                Monthly cost depends on usage: $0.0004 per 1k requests
    ├─ Select data scanned                                                Monthly cost depends on usage: $0.002 per GB
    └─ Select data returned                                               Monthly cost depends on usage: $0.0007 per GB

 module.prod.aws_s3_bucket.runtime_artifacts
 └─ Standard
    ├─ Storage                                                            Monthly cost depends on usage: $0.023 per GB
    ├─ PUT, COPY, POST, LIST requests                                     Monthly cost depends on usage: $0.005 per 1k requests
    ├─ GET, SELECT, and all other requests                                Monthly cost depends on usage: $0.0004 per 1k requests
    ├─ Select data scanned                                                Monthly cost depends on usage: $0.002 per GB
    └─ Select data returned                                               Monthly cost depends on usage: $0.0007 per GB

 Project total                                                                                                                    $1.80

 OVERALL TOTAL                                                                                                                   $5.10

──────────────────────────────────
137 cloud resources were detected:
∙ 39 were estimated
∙ 70 were free
∙ 28 are not supported yet, see https://infracost.io/requested-resources:
  ∙ 8 x aws_bedrockagentcore_gateway_target
  ∙ 2 x aws_amplify_app
  ∙ 2 x aws_bedrockagentcore_agent_runtime
  ∙ 2 x aws_bedrockagentcore_agent_runtime_endpoint
  ∙ 2 x aws_bedrockagentcore_gateway
  ∙ 2 x aws_bedrockagentcore_memory
  ∙ 2 x aws_bedrockagentcore_oauth2_credential_provider
  ∙ 2 x aws_bedrockagentcore_workload_identity
  ∙ 2 x aws_cognito_identity_pool
  ∙ 2 x aws_cognito_user_pool
  ∙ 2 x aws_cognito_user_pool_domain

┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━┳━━━━━━━━━━━━┓
┃ Project                                            ┃ Baseline cost ┃ Usage cost* ┃ Total cost ┃
┣━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━╋━━━━━━━━━━━━━━━╋━━━━━━━━━━━━━╋━━━━━━━━━━━━┫
┃ dr                                                 ┃            $2 ┃           - ┃         $2 ┃
┃ global                                             ┃            $2 ┃           - ┃         $2 ┃
┃ prod                                               ┃            $2 ┃           - ┃         $2 ┃
┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┻━━━━━━━━━━━━━━━┻━━━━━━━━━━━━━┻━━━━━━━━━━━━┛
```

</details>

---

## 📊 Observability

- **CloudWatch Log Groups** per Lambda and CloudTrail (KMS-encrypted)
- **CloudWatch Metric Alarms** — `Errors >= 1` in 5 min window for each MCP Lambda
- **AWS X-Ray** active tracing on all Lambda functions
- **SNS email alerts** — configurable via `alarm_notification_emails` variable
- **CloudTrail** multi-region management events with CW Logs integration

---

## 💻 Local Frontend Development

The frontend is a React application built with Vite and TailwindCSS.

### 🖼️ UI Preview
![Local UI Preview](./Local-UI.png)

### 🧪 Mock Mode
You can run the frontend completely locally without connecting to the AWS backend. We use Vite Aliases to dynamically swap in dummy data and bypass Cognito authentication, ensuring the production AWS code remains perfectly clean.

```bash
cd frontend
npm install
npm run dev:mock
```
This instantly logs you in and populates the dashboard with simulated AWS billing metrics and Bedrock Agent responses.

### 🔌 Real Environment
To connect to your live AWS infrastructure, fill in `frontend/.env.local` with your Terraform outputs:
```bash
cd frontend
npm install
npm run dev
```

---

## 🚀 Getting Started

### Prerequisites
- Terraform ≥ 1.8
- AWS CLI configured with appropriate credentials
- An existing Route 53 public hosted zone (for the `global` stack)

### 1 — Deploy Production Stack

```bash
cd terraform/prod

# Copy and fill in your backend config
cp backend.tf.example backend.tf

# Copy and fill in your variables
cp terraform.tfvars.example terraform.tfvars

terraform init
terraform validate
terraform plan
terraform apply
```

### 2 — Deploy DR Stack

```bash
cd terraform/dr

cp backend.tf.example backend.tf
cp terraform.tfvars.example terraform.tfvars

terraform init
terraform validate
terraform plan
terraform apply
```

### 3 — Deploy Global DNS Failover

```bash
cd terraform/global

# Requires prod and dr state bucket details in tfvars
cp backend.tf.example backend.tf
cp terraform.tfvars.example terraform.tfvars

terraform init
terraform validate
terraform plan
terraform apply
```

### Key Variables (per stack)

| Variable | Required | Description |
|----------|----------|-------------|
| `aws_region` | ✅ | Target AWS region |
| `project_name` | ✅ | Used as naming prefix (letters, numbers, hyphens, 3–40 chars) |
| `bedrock_model_id` | ✅ | Bedrock model ID, e.g. `anthropic.claude-sonnet-4-5-20251112-v1:0` |
| `cognito_callback_urls` | ✅ | OAuth callback URLs for the frontend |
| `cognito_logout_urls` | ✅ | OAuth logout URLs for the frontend |
| `tags` | ✅ | Must include `Owner`, `CostCenter`, `Application` |
| `knowledge_base_id` | ➖ | Bedrock Knowledge Base ID (optional — KB MCP returns empty if unset) |
| `monthly_budget_limit_usd` | ➖ | Budget limit in USD (default `1000`) |
| `alarm_notification_emails` | ➖ | Email list for CloudWatch alarm SNS notifications |
| `lambda_reserved_concurrency` | ➖ | Per-Lambda concurrency cap (default `-1` = account pool) |
| `enable_termination_protection` | ➖ | `prevent_destroy` on critical resources (default `true`) |

---

## 📝 Notes

> **Runtime vs. Container**: The current implementation uses a **ZIP-based** AgentCore runtime (`S3 → ZIP`). The LLD-PROD diagram shows a CodeBuild + ECR pipeline — if a container runtime is required, `aws_codebuild_project` and `aws_ecr_repository` resources must be added.

> **S3 Cross-Region Replication**: Each environment stack creates independent S3 buckets. For true artifact DR sync, add `aws_s3_bucket_replication_configuration` or ensure your deployment pipeline uploads artifacts to both regional buckets.
