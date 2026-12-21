# Secret configuration

This directory stores SOPS-encrypted configuration consumed by Terraform and
Kubernetes. Secret names and values are intentionally omitted from
documentation.

The repository-level `.sops.yaml` defines which files are encrypted and which
recipients can access them:

- Files under `secrets/` use PGP recipients for Terraform and legacy Kubernetes
  secret configuration.
- Files under `k8s/infrastructure/` and `k8s/apps/` named `*.secret.yaml` or
  `*.sops.yaml` use the age recipient and are decrypted by Flux in the cluster.

SOPS metadata remains visible; secret values must remain encrypted in version
control and at rest.

## Safe operating workflow

Run these commands from the repository root.

### Verify decryption access

Send decrypted output to `/dev/null` to verify local decryption without
displaying the document:

```sh
sops decrypt secrets/terraform.sops.yaml >/dev/null
```

A zero exit status confirms that the current GPG keyring can decrypt the file.
Verify age-encrypted manifests the same way:

```sh
sops decrypt k8s/apps/production/<app-name>/<secret-name>.secret.yaml >/dev/null
```

### Edit encrypted configuration

Use SOPS' editor workflow to edit an existing encrypted file:

```sh
sops secrets/terraform.sops.yaml
```

SOPS encrypts the document again when the editor closes. Do not edit the
encrypted file directly or copy decrypted output into logs, tickets, or chat.

### Encrypt a plaintext file for the first time

Only run this command when the target file has no SOPS metadata:

```sh
sops encrypt --in-place secrets/terraform.sops.yaml
```

All configured PGP recipients must be available and capable of encryption.
Operators also need access to a matching private key to decrypt.

### Apply legacy Kubernetes secrets

For legacy Secret manifests stored under `secrets/`, pipe decrypted output
directly to `kubectl`; do not print decrypted values to the terminal:

```sh
sops decrypt secrets/<name>.secret.yaml | kubectl apply -n <namespace> -f -
```

Do not apply `*.secret.yaml` manifests under `k8s/infrastructure/` or
`k8s/apps/` manually. Commit and push them so Flux decrypts and applies them.

### Encrypt Flux-managed Kubernetes Secrets (age)

Secret manifests under `k8s/infrastructure/` and `k8s/apps/` must use a
`*.secret.yaml` filename. `.sops.yaml` encrypts their `data` and `stringData`
fields with the age recipient and leaves metadata readable.

Create the plaintext manifest at its final path, then encrypt it in place from
the repository root:

```sh
sops encrypt --in-place k8s/apps/production/<app-name>/<secret-name>.secret.yaml
```

Edit an existing encrypted manifest with `sops <path>`; SOPS re-encrypts it
when the editor closes. Flux decrypts these manifests with the age private key
stored in the `sops-age` Secret in `flux-system`. Create or update that Secret
on the production cluster with the production kubeconfig:

```sh
export KUBECONFIG="$HOME/.kube/config-sman3palu"
kubectl create secret generic sops-age \
  --namespace flux-system \
  --from-file=age.agekey="$HOME/.config/sops/age/keys.txt" \
  --dry-run=client -o yaml | kubectl apply -f -
```

Do not commit the age private key (`age.agekey`, `keys.txt`) or the `sops-age`
Secret manifest. The public age recipient in `.sops.yaml` is safe to commit.

## Recipient changes

Recipient policy is managed in the root `.sops.yaml`. Before changing PGP or
age recipients, confirm that the replacement recipients can encrypt and that
intended operators can decrypt. Re-encrypt existing files with
`sops updatekeys <path>`, then verify decryption before relying on the change.

Never remove the last working recipient before validating its replacement.
Private PGP and age keys must never be stored in this repository.

## Troubleshooting

| Error | Meaning and next step |
| --- | --- |
| `sops metadata not found` | The file is plaintext. Encrypt it with the first-time command above. |
| `Unusable public key` | A configured recipient is unavailable or cannot encrypt. Verify the public key and its encryption capability. |
| Decryption cannot find a key | The active GPG keyring has no matching private key. Use the approved private key securely. |
| Age decryption fails | Confirm the age private key exists at `~/.config/sops/age/keys.txt` or the configured key path, and that its public recipient is listed in `.sops.yaml`. |
| Flux cannot decrypt a Secret | Confirm the `sops-age` Secret exists in `flux-system` with key `age.agekey`, and that the manifest is named `*.secret.yaml` under `k8s/infrastructure/` or `k8s/apps/`. |

Treat encrypted files, Terraform state, and backups as sensitive operational
data. Never commit plaintext secret files or decrypted temporary copies.
