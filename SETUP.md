# Azure IaC Platform — Setup Guide

## Architecture at a Glance

```
                        ┌─────────────────────────────────────────────┐
                        │              Azure Front Door                │
                        │   WAF → Geo-routing rule set → Origins       │
                        └──────────────┬──────────────────┬───────────┘
                                       │                  │
                              US (70%) │                  │ EU (30%)
                                       ▼                  ▼
                              ┌─────────────┐    ┌─────────────────┐
                              │ App Service │    │ App Service     │
                              │ (East US)   │    │ (West Europe)   │
                              └──────┬──────┘    └────────┬────────┘
                                     │                    │
                              ┌──────▼──────────────────────────────┐
                              │         Azure App Configuration      │
                              │         Feature Flags (by ticket)    │
                              └──────────────────────────────────────┘
```

## Prerequisites

- Terraform >= 1.6
- Azure CLI authenticated (`az login`)
- Contributor on the subscription
- Azure DevOps organisation

## Quick Start

```bash
# 1. Create Terraform state backend (one-time)
az group create -n rg-terraform-state -l eastus
az storage account create -n stterraformstate -g rg-terraform-state --sku Standard_LRS
az storage container create -n tfstate --account-name stterraformstate

# 2. Init & plan for dev
cd azure-iac
terraform init
terraform plan -var-file=environments/dev/terraform.tfvars -out dev.plan

# 3. Apply dev
terraform apply dev.plan

# 4. Apply prod
terraform plan -var-file=environments/prod/terraform.tfvars -out prod.plan
terraform apply prod.plan
```

## Ticket-Driven Deploys

Every resource is tagged with `ticket = var.ticket_number`.  
Pass the ticket at plan time:

```bash
terraform plan \
  -var-file=environments/prod/terraform.tfvars \
  -var="ticket_number=PROJ-1234" \
  -out proj1234.plan
```

Feature flags are labelled with the ticket number in App Configuration,
so you can filter by label to see exactly what changed per ticket.

## CI/CD Pipeline

1. Import `.devops/azure-pipelines.yml` into Azure DevOps.
2. Create a **Variable Group** named `pipeline-secrets` linked to Key Vault `kv-<prefix>-pipe`.
3. Map these secrets as pipeline variables:
   - `acr-login-server`
   - `app-service-name`
   - `resource-group-name`
4. Create **Environments** in Azure DevOps:
   - `dev` — no checks
   - `staging` — no checks
   - `production-approval` — **Add Approvals & Checks → Approvals** (this is the ONE approval button)
   - `production` — no additional checks
5. Create a Service Connection named `sc-<resourcegroup>` using the SP credentials from Key Vault.

## Runtimes

| Runtime | `app_runtime` value | Example `runtime_version` |
|---------|---------------------|---------------------------|
| Node.js | `node`              | `18-lts`                  |
| Python  | `python`            | `3.11`                    |
| .NET    | `dotnet`            | `8.0`                     |
| Java    | `java`              | `17`                      |
| Go      | `go`                | `1.22`                    |
| PHP     | `php`               | `8.2`                     |

## Traffic Routing

`traffic_routing_rules` in `terraform.tfvars` controls geo-based routing.
The `weight` field is used as priority within Front Door origin groups.
The EU geo-match rule targets: DE, FR, GB, NL, ES, IT, PL, SE.
Edit `modules/traffic_routing/main.tf` to add/remove countries.

## Feature Flags

Flags are stored in Azure App Configuration.
Label = ticket number for full traceability.

Read them in your app:
```js
// Node.js example
const { AppConfigurationClient } = require("@azure/app-configuration");
const client = new AppConfigurationClient(process.env.AZURE_APP_CONFIG_ENDPOINT);
const flag = await client.getConfigurationSetting({
  key: ".appconfig.featureflag/feature-new-ui",
  label: "PROJ-1234"
});
```

## IAM — Developer Role

One custom RBAC role `Developer-<prefix>` is assigned to an Azure AD group.
Permissions: deploy code, read logs, manage feature flags.
Denied: delete infrastructure, write/delete Key Vault, manage IAM.

Add/remove developers via `developer_group_members` in tfvars.
