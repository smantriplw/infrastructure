# Secret configuration

This directory stores SOPS-encrypted configuration consumed by Terraform and
Kubernetes. Secret names and values are intentionally omitted from
documentation.

The repository-level `.sops.yaml` defines which files are encrypted and which
PGP recipients can access them. SOPS metadata remains visible; secret values
must remain encrypted in version control and at rest.

## Safe operating workflow

Run these commands from the repository root.

### Verify decryption access

Send decrypted output to `/dev/null` to verify local decryption without
displaying the document:

```sh
sops decrypt secrets/terraform.sops.yaml >/dev/null
```

A zero exit status confirms that the current GPG keyring can decrypt the file.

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

### Apply Kubernetes secrets

Pipe decrypted Kubernetes Secret manifests directly to `kubectl`; do not print
decrypted values to the terminal:

```sh
sops decrypt secrets/vaultwarden.secret.yaml | kubectl apply -n internal -f -
sops decrypt secrets/vaultwarden-postgres.secret.yaml | kubectl apply -n internal -f -
```

## Recipient changes

Recipient policy is managed in the root `.sops.yaml`. Before changing it,
confirm that the replacement recipients can encrypt and that intended
operators can decrypt. Update existing encrypted files using SOPS' key-update
workflow, then verify decryption before relying on the change.

Never remove the last working recipient before validating its replacement.
Private PGP keys must never be stored in this repository.

## Troubleshooting

| Error | Meaning and next step |
| --- | --- |
| `sops metadata not found` | The file is plaintext. Encrypt it with the first-time command above. |
| `Unusable public key` | A configured recipient is unavailable or cannot encrypt. Verify the public key and its encryption capability. |
| Decryption cannot find a key | The active GPG keyring has no matching private key. Use the approved private key securely. |

Treat encrypted files, Terraform state, and backups as sensitive operational
data. Never commit plaintext secret files or decrypted temporary copies.
