# SMAN 3 Palu Infrastructure

Infrastructure as code for the Proxmox VE and K3s environments supporting
SMAN 3 Palu. This repository brings together virtual machine provisioning,
encrypted infrastructure configuration, and Kubernetes cluster resources.

## Platform overview

| Platform | Role |
| --- | --- |
| Proxmox VE | Hosts virtual machines provisioned through Terraform. |
| K3s / Kubernetes | Hosts cluster resources and integration smoke tests. |
| Flux CD | Reconciles Kubernetes resources from `main` into the production cluster. |
| SOPS | Protects secret definitions using PGP for `secrets/` and age for Flux-managed `k8s/` manifests. |

## Project structure

```text
.
├── .gitignore
├── .sops.yaml
├── README.md
├── k8s/
│   ├── README.md
│   ├── apps/
│   │   └── production/
│   │       ├── kustomization.yaml
│   │       └── vaultwarden/
│   │           ├── kustomization.yaml
│   │           ├── vaultwarden.yaml
│   │           ├── vaultwarden.secret.yaml
│   │           └── vaultwarden-postgres.secret.yaml
│   ├── clusters/
│   │   └── production/
│   │       ├── apps.yaml
│   │       └── infrastructure.yaml
│   ├── infrastructure/
│   │   └── production/
│   │       ├── kustomization.yaml
│   │       ├── namespace-internal.yaml
│   │       └── storageclass-longhorn-rwx.yaml
│   ├── longhorn/
│   ├── tests/
│   ├── test_proxmox_csi.yaml
│   └── whoami.yaml
├── secrets/
│   ├── README.md
│   ├── longhorn-ui-basic-auth.credentials.sops.yaml
│   ├── longhorn-ui-basic-auth.secret.yaml
│   └── terraform.sops.yaml
└── terraform/
    ├── readme.md
    ├── .terraform.lock.hcl
    ├── main.tf
    ├── providers.tf
    └── variables.tf
```

| Area | Responsibility |
| --- | --- |
| `.sops.yaml` | Defines SOPS file-matching, PGP recipients for `secrets/`, and age recipients for Flux-managed `k8s/` paths. |
| Flux CD | Reconciles `k8s/clusters/production`, `k8s/infrastructure/production`, and `k8s/apps/production` from `main`. |
| `terraform/` | Defines Proxmox provisioning and Terraform provider configuration. |
| `k8s/` | Holds Flux manifests, resource definitions, and configuration for K3s clusters. |
| `secrets/` | Holds encrypted secret definitions used by infrastructure automation. |

Generated Terraform state, local variable files, and the `.terraform/` working
directory are environment-specific artifacts and are not part of the shared
project structure.

## Documentation

Technical workflows and implementation details live in the guides for each area:

- [Terraform](./terraform/readme.md): module structure, inputs, execution flow,
  and operational notes.
- [K3s configuration](./k8s/README.md): cluster configuration, Flux layout,
  production bootstrap, app onboarding, and operating guidance.
- [Secret management](./secrets/README.md): SOPS handling, PGP and age
  recipients, and recipient management.

## Operational notes

- Secret definitions are maintained in encrypted form. Secret contents are
  intentionally not listed in this overview.
- Terraform uses local state unless a remote backend is configured. State and
  backups may contain sensitive operational data and must be protected.
- The Proxmox provider currently disables TLS certificate verification.
  Review this setting and use a trusted certificate wherever possible.
- Kubernetes resources in this repository include smoke-test configuration;
  review cluster requirements and operational impact before deploying them.
- Keep environment-specific Terraform variable files and generated state out
  of version control.
- Commit and push changes under `k8s/clusters/`, `k8s/infrastructure/`, and
  `k8s/apps/` for Flux to reconcile. Do not apply those directories as a whole
  with `kubectl`.
- The `sops-age` Secret in `flux-system` holds the age private key used by Flux.
  Never commit the private key or the Secret manifest.
- Run Flux bootstrap against the production kubeconfig described in
  [`k8s/README.md`](./k8s/README.md), never against a local development context.
