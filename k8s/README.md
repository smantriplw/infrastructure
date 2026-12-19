# K3s configuration

This directory holds the repository's Kubernetes/K3s resource definitions and
cluster-specific configuration. Proxmox provisioning remains in the Terraform
module.

Sensitive values belong in the encrypted secret configuration, not in
unencrypted Kubernetes manifests. The secret-handling workflow is documented in
[`../secrets/README.md`](../secrets/README.md).

## Before applying changes

1. Install `kubectl` and confirm that it is configured for the intended
   cluster.
2. Review the manifests and confirm that all referenced APIs, controllers,
   storage classes, and gateways exist in that cluster.
3. Check the namespace and resource scope. The current configuration uses the
   `default` namespace for its workloads.
4. Preview the changes before applying them.

```sh
kubectl config current-context
kubectl diff -n default -f k8s/
```

## Apply and verify

Apply the configuration from the repository root:

```sh
kubectl apply -n default -f k8s/
```

Inspect the resources and events in the target namespace:

```sh
kubectl get all -n default
kubectl get pvc -n default
kubectl get httproute -n default
kubectl get events -n default --sort-by=.lastTimestamp
```

Use the relevant controller or pod logs when a resource is not becoming ready.
For storage-backed workloads, confirm that claims are bound and mounted before
considering the integration healthy.

## Remove resources

This command removes every resource defined in the directory. Review the
impact and persistent-volume reclaim policy before running it:

```sh
kubectl delete -n default -f k8s/
```

## Troubleshooting

| Symptom | Checks |
| --- | --- |
| Resources are rejected | Confirm the active context, namespace, API versions, and required CRDs. |
| Workloads do not become ready | Inspect pod events, container status, and logs; verify referenced images and dependencies. |
| Routes are not accepted | Check the Gateway API installation, gateway/listener configuration, and DNS/network reachability. |
| Persistent claims remain pending | Check the storage class, CSI controller/node components, and backend storage health. |
