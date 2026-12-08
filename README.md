# Personal infrastructure

Terraform manages the AWS static sites and DNS in the `grahamgilbert/terraform-repo`
HCP Terraform workspace. HCP Terraform's VCS integration owns remote plans and
applies; GitHub Actions runs formatting and validation without cloud credentials.

## Terraform runtime upgrade

The target CLI version is **1.17.3**, recorded in `.terraform-version` and consumed
by CI. AWS is pinned to **3.76.1** with a committed dependency lock file. Keeping
the provider fixed separates the Terraform runtime migration from a later AWS
provider upgrade. The DNS module explicitly declares `hashicorp/aws`. The unused
Google provider configurations have been removed; the current state contains
only AWS resources.

The live workspace and remote state were upgraded from **0.12.24** to **1.17.3**
on 2026-12-08. The final state is serial **87**, version
`sv-zXpBemaqLVyfc228`. Automatic apply is **disabled**.

The runtime and state migration is complete. Merge the repository changes into
`master` so VCS-driven runs use the same CLI and provider pins as the migrated
workspace. The reviewed final configuration was uploaded directly to HCP
Terraform for the migration. TLS policy changes remain on their separate branch.

### Migration record

All stages ran in the existing HCP Terraform workspace and completed with
**zero resource additions, changes, or deletions**. Each stage persisted a new
remote state version; the first migrated the legacy provider address to
`registry.terraform.io/hashicorp/aws`.

| Terraform version | Remote state serial | Completed run |
| --- | --- | --- |
| 0.13.7 | 84 | [Migration](https://app.terraform.io/app/grahamgilbert/workspaces/terraform-repo/runs/run-RFp5eyrMozcTJFcB) |
| 0.14.11 | 85 | [Migration](https://app.terraform.io/app/grahamgilbert/workspaces/terraform-repo/runs/run-FPvVk5FUDFgMN329) |
| 1.0.11 | 86 | [Migration](https://app.terraform.io/app/grahamgilbert/workspaces/terraform-repo/runs/run-BBRgXo9tmJdVDj4x) |
| 1.17.3 | 87 | [Migration](https://app.terraform.io/app/grahamgilbert/workspaces/terraform-repo/runs/run-6G1dTNiTyHFNFirt) |

Automatic apply was disabled before migration. The API runs used
`auto-apply: false` and `allow-empty-apply: true` to persist the runtime changes
without resource mutations. State backups were saved before and after every
stage in a private directory outside the repository:
`/private/tmp/terraform-version-upgrade/production-backups/`. Remote state history
is also retained in HCP Terraform. State contains deployment credentials and
must stay out of version control.

References: [HashiCorp's staged upgrade guidance](https://www.ibm.com/support/pages/node/7265595),
[HCP Terraform run API, including empty applies and speculative version overrides](https://developer.hashicorp.com/terraform/cloud-docs/api-docs/run),
and [Terraform 1.x compatibility](https://developer.hashicorp.com/terraform/language/v1-compatibility-promises).

### Verification

```sh
terraform version
terraform fmt -check -recursive
terraform init -backend=false -input=false -lockfile=readonly
terraform validate -no-color
```

Use 1.17.3 for these local checks. `-backend=false` keeps initialization independent
of the remote workspace. Existing S3 deprecation warnings remain for the separate
AWS provider migration.

Before production migration, a Terraform 0.13.7 speculative plan against live
state serial 83 and a Terraform 1.17.3 rehearsal against a private migrated state
copy both completed with no changes. Formatting, initialization with the locked
provider, and validation also passed on 1.17.3.

The [post-migration speculative plan](https://app.terraform.io/app/grahamgilbert/workspaces/terraform-repo/runs/run-HSTkKU9xXbdfkBuP)
against remote state serial 87 completed with no changes on 1.17.3. HTTPS checks
returned 200 for `grahamgilbert.com`, `gilbertworks.co`, and the
`www.gilbertworks.co` redirect to `gilbertworks.co` after migration.

After the runtime upgrade, upgrade the AWS provider and review its S3 migration
requirements before selecting a 2025 CloudFront TLS policy. The current upgrade
does not change bucket settings, origins, certificates, DNS records, or TLS policy.
