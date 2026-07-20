#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# One-time setup: federate GitHub Actions with Azure via OIDC.
# Creates an app registration + service principal, adds a federated credential
# scoped to this repo's main branch, and grants ONLY the roles the pipeline
# needs (least privilege — no Contributor, no client secrets).
#
# Run from Linux Mint after: az login
# -----------------------------------------------------------------------------
set -euo pipefail

GITHUB_ORG="kingsrule50"
GITHUB_REPO="azure-static-website-lab"
APP_NAME="github-actions-static-web"
SUBSCRIPTION_ID="b1f22cc6-e2e2-4271-8d3b-b16fd3f6cc88"
RESOURCE_GROUP="RG-StaticWebLab"

echo "==> Creating app registration: $APP_NAME"
APP_ID=$(az ad app create --display-name "$APP_NAME" --query appId -o tsv)
echo "    App (client) ID: $APP_ID"

echo "==> Creating service principal"
az ad sp create --id "$APP_ID" --query id -o tsv

echo "==> Adding federated credential for $GITHUB_ORG/$GITHUB_REPO (main branch)"
az ad app federated-credential create --id "$APP_ID" --parameters "{
  \"name\": \"github-main-branch\",
  \"issuer\": \"https://token.actions.githubusercontent.com\",
  \"subject\": \"repo:${GITHUB_ORG}/${GITHUB_REPO}:ref:refs/heads/main\",
  \"audiences\": [\"api://AzureADTokenExchange\"]
}"

echo "==> Waiting for SP propagation..."
sleep 20

SCOPE="/subscriptions/${SUBSCRIPTION_ID}/resourceGroups/${RESOURCE_GROUP}"

echo "==> Granting 'Storage Blob Data Contributor' on $RESOURCE_GROUP (least privilege)"
az role assignment create \
  --assignee "$APP_ID" \
  --role "Storage Blob Data Contributor" \
  --scope "$SCOPE"

echo "==> Granting 'Reader' on $RESOURCE_GROUP (needed for 'az storage account show')"
az role assignment create \
  --assignee "$APP_ID" \
  --role "Reader" \
  --scope "$SCOPE"

TENANT_ID=$(az account show --query tenantId -o tsv)

cat <<EOF

============================================================
 Setup complete. Add these as GitHub Actions VARIABLES
 (Repo -> Settings -> Secrets and variables -> Actions -> Variables):

   AZURE_CLIENT_ID        = $APP_ID
   AZURE_TENANT_ID        = $TENANT_ID
   AZURE_SUBSCRIPTION_ID  = $SUBSCRIPTION_ID
   STORAGE_ACCOUNT        = <run 'terraform output storage_account_name'>

 No secrets are stored anywhere. Authentication is via
 short-lived OIDC tokens exchanged at workflow runtime.
============================================================
EOF
