# Secure Static Website Hosting on Azure — Terraform + GitHub Actions (OIDC)

> **Live site:** https://REPLACE-AFTER-DEPLOY.z13.web.core.windows.net/ ← *(update after `terraform apply`)*

I built this lab to demonstrate a complete, production-style delivery workflow on the smallest possible footprint: a static website on Azure Blob Storage. The point isn't the website — it's the pipeline. Terraform provisions and hardens the infrastructure; GitHub Actions deploys content automatically on every push to `main`, authenticating to Azure through **OIDC federation with zero stored secrets**.

## Architecture

```
 Developer                GitHub                          Azure
 ─────────                ──────                          ─────
 git push main ──────▶ Actions workflow ──OIDC token──▶ Entra ID (federated credential)
                            │                                │  issues short-lived token
                            │                                ▼
                            └──── az storage blob ────▶ Storage Account (LRS)
                                  upload-batch              └─ $web container
                                                                 │
                    Recruiter's browser ◀───── HTTPS / TLS 1.2 ──┘
                                               (static website endpoint)
```

*(Replace with rendered diagram: `docs/architecture.png`)*

## What I designed and why

- **Terraform-managed infrastructure.** Resource group, storage account, and static website configuration are all declared in code, with remote state stored in my central Terraform state storage account (`static-website.tfstate`) — the same state management pattern I use across my entire lab series.
- **Security hardening by default.** HTTPS-only traffic, TLS 1.2 minimum, and anonymous blob access fully disabled — the static website is served through the dedicated web endpoint, so public blob access is never required.
- **Zero stored credentials.** The GitHub Actions pipeline authenticates through an Entra ID app registration with a **federated credential** scoped to this repository's `main` branch. There is no client secret to leak, rotate, or expire. Azure issues a short-lived token at workflow runtime.
- **Least-privilege RBAC.** The pipeline identity holds only `Storage Blob Data Contributor` and `Reader` on the lab resource group — it cannot create, modify, or delete infrastructure.
- **Separation of concerns.** Terraform owns the infrastructure lifecycle; the CI/CD pipeline owns only content. Neither can do the other's job.

## Repository structure

```
├── terraform/           # Infrastructure as Code (azurerm ~> 4.0)
│   ├── providers.tf     #   provider + remote state backend
│   ├── main.tf          #   RG, hardened storage account, static website
│   ├── variables.tf
│   └── outputs.tf       #   site URL + storage account name
├── site/                # Website content — deployed by CI/CD, not Terraform
│   ├── index.html
│   └── 404.html
├── .github/workflows/
│   └── deploy.yml       # OIDC login → upload-batch to $web
├── scripts/
│   └── setup-oidc.sh    # one-time app registration + federated credential + RBAC
└── docs/screenshots/    # validation evidence
```

## Deployment walkthrough

**1. Provision infrastructure**

```bash
cd terraform
terraform init
terraform plan
terraform apply
terraform output website_url
```

**2. One-time OIDC federation setup**

```bash
az login
bash scripts/setup-oidc.sh
```

Then add the four values it prints as GitHub Actions **variables** (not secrets — none of them are sensitive):
`AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, `STORAGE_ACCOUNT`.

**3. Deploy content**

```bash
git add site/ && git commit -m "Update site" && git push
```

The workflow triggers on any push touching `site/**`, logs in via OIDC, and uploads to `$web`. The site updates in seconds.

## Validation evidence

*(Screenshot targets — capture during recording session)*

1. `terraform apply` output showing resources created + `website_url` output
2. Azure Portal — storage account **Configuration** blade showing *Secure transfer required: Enabled* and *Minimum TLS: 1.2*
3. Azure Portal — **Static website** blade showing enabled state and primary endpoint
4. GitHub Actions — successful workflow run with the OIDC login step expanded
5. Entra ID — app registration **Certificates & secrets** blade showing the federated credential and **zero client secrets**
6. IAM blade on the resource group showing only the two least-privilege role assignments
7. The live site in a browser with the padlock/HTTPS visible
8. A failed anonymous access attempt against a direct blob URL (proof public access is disabled)

## Cost

Standard LRS storage with two HTML files costs effectively nothing (fractions of a cent per month). Unlike my VM-based labs, this one stays running permanently — the live URL above is always available.

## Key takeaways

- OIDC workload identity federation eliminates the most common CI/CD security failure: leaked long-lived cloud credentials in pipeline secrets.
- Static website hosting on Blob Storage works with anonymous blob access completely disabled — the `$web` container is served via a dedicated endpoint, a nuance many guides get wrong.
- In azurerm provider v4.x, static website configuration moved from an inline block to the standalone `azurerm_storage_account_static_website` resource.
- Keeping content deployment out of Terraform (no `azurerm_storage_blob` resources) means content changes never touch infrastructure state.

---

*Lab in my Enterprise Azure Infrastructure Automation portfolio · [github.com/kingsrule50](https://github.com/kingsrule50)*
