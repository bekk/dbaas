# dbaas

Terraform PoC for running CloudNativePG databases on a private GKE cluster in
GCP, exposed through Istio Gateway API with TLS passthrough.

The default deployment targets `europe-north2` and project
`platform-engineering-25-26`.

## What This Creates

- GCP APIs for Compute and GKE.
- A regional VPC, subnet, secondary pod/service ranges, Cloud Router, and Cloud NAT.
- A private GKE cluster using Dataplane V2.
- A spot-only N4 node pool using Hyperdisk Balanced.
- Istio ambient components:
  - `base`
  - `istiod`
  - `cni`
  - `ztunnel`
- Gateway API experimental CRDs pinned to `v1.4.0`.
- An Istio-managed external Gateway for PostgreSQL traffic.
- cert-manager with an ACME `ClusterIssuer`.
- kube-prometheus-stack and Grafana.
- CloudNativePG operator with PodMonitor and Grafana dashboard support.
- A sample database module instance named `evenh`.

## Architecture

![DBaaS PoC architecture](docs/architecture.svg)


## Repository Layout

```text
infra.tf                  Root infrastructure wiring
main.tf                   Example DB instance and root DB output
outputs.tf                Shared root outputs
terraform.tf              Backend and provider configuration
variables.tf              Root variables

modules/k8s               GKE, VPC, subnet, NAT
modules/istio             Istio, Gateway API, Gateway, external IP
modules/addons            cert-manager, Prometheus/Grafana, CloudNativePG
modules/db                One managed CloudNativePG database instance

hack/get-cluster.sh       Configure kubeconfig context
hack/grafana.sh           Port-forward Grafana
```

## Prerequisites

- Terraform `>= 1.14.9`
- `gcloud` authenticated for the target GCP project
- Access to the GCS backend bucket `dbaas-tf`
- `kubectl`
- `psql` with support for `sslnegotiation=direct` for TLSRoute/SNI access

## Apply

Initialize Terraform:

```sh
terraform init
```

Apply:

```sh
terraform apply
```

Get cluster credentials:

```sh
./hack/get-cluster.sh
```

The script creates/renames the kubeconfig context to:

```text
bekk-pe-dbaas
```

## Database Module

The root module creates database instances with `for_each`:

```hcl
locals {
  instance_names = toset([
    "itworks"
  ])
}

module "postgres" {
  source     = "./modules/db"
  for_each   = local.instance_names
  name       = each.key
  depends_on = [module.addons]
}

output "postgres_creds" {
  value = {
    for name, instance in module.postgres : name => nonsensitive(instance.credentials)
  }
}
```

Because the module uses `for_each`, `module.postgres` is a map, not a list. Use
a `for` expression when propagating outputs from all database instances.

The DB module creates:

- Namespace `managed-db-<name>`
- Ambient namespace label: `istio.io/dataplane-mode=ambient`
- Let's Encrypt serving certificate for `<name>.pg.bekk.evenh.net`
- CloudNativePG `Cluster`
- Gateway API `TLSRoute`
- Prometheus `PodMonitor`
- A visible PoC output with a ready-to-paste `psql` command

## Connecting To PostgreSQL

Terraform outputs a map of `psql` commands keyed by instance name:

```sh
terraform output postgres_creds
```

The command is intentionally quoted because libpq connection strings must be
passed as one shell argument:

```sh
psql "host=itworks.pg.bekk.evenh.net port=5432 dbname=app user=app password=... sslmode=require sslnegotiation=direct"
```

`sslnegotiation=direct` is required for the Istio `TLSRoute`. A plain `telnet`
or default PostgreSQL SSL negotiation does not send a TLS ClientHello with SNI as
the first bytes, so the Gateway cannot select the TLSRoute.

## Grafana

Grafana is internal-only. Port-forward it:

```sh
./hack/grafana.sh
```

Credentials:

```text
admin / bekk
```

Then open:

```text
http://localhost:8080
```

## Important Notes

- This is a PoC. Some outputs intentionally unwrap secrets with `nonsensitive()`.
- GKE managed observability is disabled to reduce cost.
- The node pool is spot-only, so workloads may be interrupted.
- `dynamic-rwo` is used for database PVCs so GKE can choose Hyperdisk on N4.
- Hyperdisk Balanced requires at least `4Gi`, so the DB module defaults to `4Gi`.
- Gateway API CRDs are pinned to `v1.4.0` because Istio `1.29.2` ignores
  `TLSRoute` from Gateway API `v1.4.1`.
- Released PVs should not be retained for this PoC; the Google-provided
  `dynamic-rwo` StorageClass uses reclaim policy `Delete`.
