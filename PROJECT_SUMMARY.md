# TrueWordPress Enterprise: Project Summary

**Version:** 2.0 (December 2026)
**Tool:** OpenTofu 1.8+ (migrated from Terraform)
**Status:** passes all local checks; not yet deployed to a real cloud account

## What it is

Infrastructure as Code that deploys WordPress (nginx, PHP-FPM 8.5, managed MySQL, load balancer) on AWS, Google Cloud or Linode, in dev, staging and production sizes. See [README.md](README.md) for usage and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the design.

## Verified locally

| Check | Result |
|---|---|
| `tofu fmt -check`, `tofu validate` (3 stacks + Floci config) | Pass |
| `tofu test`, mock providers (AWS 5, GCP 3, Linode 3) | 11/11 pass |
| Bootstrap script: renders, `bash -n`, escaping, shellcheck | Pass |
| tflint | Clean |
| Trivy (HIGH/CRITICAL) | Clean; 4 accepted AWS findings documented in code |
| Floci (AWS module against a local AWS emulator) | 23 resources applied; bootstrap ran in an Ubuntu 24.04 container and WordPress loaded through nginx |

Not yet verified: a real deploy on any cloud. GCP and Linode can only be checked locally with mock providers, since no emulator exists for them.

## Version 2.0 changes (from 1.0)

### Migration to OpenTofu
- `terraform` → `tofu` everywhere; `required_version = ">= 1.8"`
- Providers: AWS `~> 6.0`, Google `~> 8.0`, Linode `~> 4.0`, Random `~> 3.6`
- Lock files committed, with hashes for macOS and Linux on amd64 and arm64 (`make lock`)

### Restructure
- `terraform/` → `infra/`: `modules/` (one per cloud), `stacks/` (one deployable root per cloud), `environments/<env>/<cloud>.tfvars`
- Each cloud has its own state, and each environment its own workspace. Before, one root deployed all three clouds at once and needed credentials for all of them.
- One shared bootstrap script instead of three copies
- One `scripts/deploy.sh <cloud> <env> [action]`; the old `deploy-*.sh` names still work

### Bugs fixed (1.0 failed `terraform init`)
- Sizing variables declared `string`/`number` with map defaults
- `terraform {}` backend blocks inside `.tfvars` files (not allowed there)
- Linode module didn't declare the `linode/linode` provider source
- `templatefile()` choked on `${APACHE_LOG_DIR}` in the bootstrap scripts
- `google_compute_http_proxy` (doesn't exist) → `google_compute_target_http_proxy`
- GCP regional IP on a global forwarding rule → global address
- AWS RDS class names (`db.t3.micro`) passed to Cloud SQL → real Cloud SQL tiers
- `linode_firewall` used old argument names; `linode_database` no longer exists in provider v4 → `linode_database_mysql_v2`
- Required provider variables (`gcp_project_id`, `linode_token`, ...) that were never used

### Fixed: deployed, but wouldn't have worked
- GCP: Cloud SQL had no private network, so `private_ip_address` was empty. Added private services access.
- GCP: servers had no public IP and no NAT, so they couldn't download packages. Added Cloud NAT.
- GCP: instance group had no named port for the backend service.
- Linode: WordPress used `db_user`/`db_password`, which Linode ignores. It now uses Linode's generated credentials over TLS, and the script creates the database.
- AWS: parameter group was created but never attached to RDS.
- AWS: subnets were hard-coded to 10.0.x.x whatever `vpc_cidr` said.
- Bootstrap: `wp-config.php` shipped with placeholder salts; passwords with `$` or `'` broke it; GCP reran the install on every boot.

### Web server
- Apache + mod_php → nginx + PHP-FPM 8.5. The nginx site handles permalinks, blocks dotfiles and `wp-config.php`, allows 64 MB uploads, and caches static files for 30 days.

### Security
- No passwords in files: `TF_VAR_db_password` (minimum 12 characters, validated)
- SSH closed by default (AWS, Linode), and limited to IAP on GCP
- AWS: servers accept HTTP only from the ALB; IMDSv2; encrypted disks; IAM policy no longer grants S3 on every bucket; optional HTTPS with `certificate_arn`
- GCP: no public IPs on servers; Cloud SQL private and TLS-only; Shielded VM
- Linode: firewall default-deny; database reachable only from the servers
- Production NodeBalancer for Linode (1.0 had 2 servers with no load balancer)

### Testing
- `make check` (no accounts), `make lint` (Docker), `make floci` (Docker). See [docs/TESTING.md](docs/TESTING.md).

## Known gaps

See "What's not built yet" in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): no auto-scaling, no shared media storage for multi-server production, no HTTPS on GCP or Linode, no monitoring alerts, state holds secrets until a remote encrypted backend is configured.
