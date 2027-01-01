# Northwind

[![apps](https://github.com/lembosproj/northwind/actions/workflows/apps.yml/badge.svg?branch=main)](https://github.com/lembosproj/northwind/actions/workflows/apps.yml)
[![charts](https://github.com/lembosproj/northwind/actions/workflows/charts.yml/badge.svg)](https://github.com/lembosproj/northwind/actions/workflows/charts.yml)
[![modules](https://github.com/lembosproj/northwind/actions/workflows/modules.yml/badge.svg)](https://github.com/lembosproj/northwind/actions/workflows/modules.yml)

The software the Lembos sample organisation runs: the workloads, the Helm charts that deploy them, and the
Terraform modules that build where they run. One repository, so a change that crosses them — a chart taking the
dependencies an app reports — is one change.

| Directory | What | Published to |
| --- | --- | --- |
| [`apps/`](apps/README.md) | the two archetype workloads and the API contracts | `ghcr.io/lembosproj/northwind/apps/{component}` |
| [`charts/`](charts/README.md) | the component blueprints' charts | `oci://ghcr.io/lembosproj/northwind/charts/{chart}` |
| [`modules/`](modules/README.md) | the resource and environment blueprints' modules, one folder per cloud | `ghcr.io/lembosproj/northwind/modules/{cloud}/{module}` |

**The platform reads the registry, never this repository's history.** A seeded blueprint version names a package
and a version and pins the manifest digest the push produced, so what the seed depends on is that each package
exists at that digest. The repository is still where a reader is linked to see the source, and where the API
contracts are served from.

## Publishing

Every artifact is versioned by a tag that names it, because one repository holds all of them:

| Tag | Publishes |
| --- | --- |
| `apps/v{version}` | every component's image, `{version}` and `sha-{commit}` |
| `charts/{chart}/v{version}` | that chart at that version |
| `modules/{cloud}/{module}/v{version}` | that module at that version (`modules/state-probe/v{version}` for the one with no cloud) |

Push tags **one at a time**. GitHub starts no workflow for a push of more than three tags, so a bulk
`git push --tags` publishes nothing and says nothing.

Each run lists the digest it produced in its summary, which is the value the platform's seed pins. A published
version is never pushed again: its digest would change under the pin, which the platform reports as a mismatch.

## Registering builds with the platform

A push that changes an app also registers each component's image with a Lembos platform as that component's
artifact, through the platform's
[publish-artifact action](https://github.com/lembosproj/platform/tree/main/src/Integrations/GitHub/publish-artifact).
The build then shows on the component's **Artifacts** tab, with this repository, the commit, the ref and the run as
its provenance. The `register` job in `apps.yml` does it after the images are pushed. It is skipped when no
platform is configured, so a fork builds without one.

It signs in as one service account for the whole northwind GitHub organisation, which is one account per CI
system. An Administrator created it in the Portal under **Organization → Service accounts**:

| Setting | Value | Why |
| --- | --- | --- |
| Name | `northwind-github` | The CI system it serves |
| Owner | **Commerce Tribe** | The lowest group above the Ordering and Checkout squads, which own every component built here. Owning a group gives the account reach over its subtree |
| Role | **Maintainer** | Holds `infrastructure:artifacts:write`, and the reads the action makes |

Creating it downloaded `<client id>.pem` once. The repository (or the organisation) holds:

| Name | Type | Value |
| --- | --- | --- |
| `LEMBOS_CLIENT_ID` | secret | The account's client id |
| `LEMBOS_PRIVATE_KEY` | secret | The whole `.pem` file |
| `LEMBOS_IDENTITY_URL` | variable | The platform's Identity Server |
| `LEMBOS_ORCHESTRATOR_URL` | variable | The platform's Orchestrator API; unset, the `register` job is skipped |

A component owned outside Commerce Tribe, such as `platform/order-flow-monitor`, is out of the account's reach.
Building one here would need an owner group above both, or a second account.

## Refreshing the documentation

Each catalog entity's documentation is a folder under [`docs/`](docs/README.md). `docs.yml` can tell the platform which
of those files a push to `main` changed, and the platform then reads again only the folders that hold them, through the
platform's [Lembos CI action](https://github.com/lembosproj/lembos-action).

The step and its push trigger are commented out, because no live installation reads this repository yet. To turn them on,
set the secrets and variables above and uncomment both. The same service account serves: **Maintainer** holds
`catalog:documentation:refresh`, and the step needs no reach over the entities' owners.

## The versions the seed expects

Every package starts at 1.0.0 in this history; the seed pins each at the version below:

| Package | Version |
| --- | --- |
| `charts/service` | 1.0.0 |
| `charts/worker` | 1.0.0 |
| `modules/aws/landing-zone` | 1.1.1 |
| `modules/aws/namespace` | 1.0.0 |
| `modules/aws/postgres` | 1.0.0 |
| `modules/aws/redis` | 1.0.0 |
| `modules/azure/landing-zone` | 1.0.0 |
| `modules/azure/namespace` | 1.0.0 |
| `modules/azure/postgres` | 1.0.0 |
| `modules/azure/redis` | 1.0.0 |
