# Architecture

TrueWordPress deploys the same WordPress setup on AWS, Google Cloud or Linode. Each cloud is an independent OpenTofu stack; they share only the server bootstrap script. Deploying to several clouds gives you separate sites, not one site spread across clouds (there is no shared database or cross-cloud failover).

## Shape of every deployment

```
            Internet
               │
        ┌──────▼──────┐
        │ Load balancer│   AWS ALB / GCP global HTTP LB / Linode NodeBalancer*
        └──────┬──────┘
         ┌─────┴─────┐
   ┌─────▼────┐ ┌────▼─────┐
   │ WordPress│ │ WordPress│   1 server (dev, staging) or 2 (production)
   │  server  │ │  server  │   Ubuntu 22.04, nginx, PHP-FPM 8.5
   └─────┬────┘ └────┬─────┘
         └─────┬─────┘
        ┌──────▼──────┐
        │ Managed MySQL│   RDS / Cloud SQL / Linode Managed Database
        └─────────────┘

* Linode dev and staging have one server and no NodeBalancer; the site is served
  from the server's public IP.
```

## Code layout

```
infra/modules/<cloud>/       resources for one cloud, no provider configuration
infra/modules/shared/        wordpress-init.sh.tftpl, used by all three modules
infra/stacks/<cloud>/        root config: provider, sizing per environment, module call
infra/environments/<env>/    <cloud>.tfvars: region, SSH, certificate
```

The stack chooses sizes from `environment` (`local.sizing` in `stacks/<cloud>/main.tf`) and passes plain values to the module. Modules never look at sizing tables, which keeps them reusable and testable.

**State:** each stack has its own state, with one workspace per environment. `aws`/`dev` and `gcp`/`production` are completely separate states, so a plan for one can never propose changes to another.

## AWS

**Network**
- VPC from `vpc_cidr` (default 10.0.0.0/16), across 2 availability zones
- Public subnets x.x.1.0/24 and x.x.2.0/24: load balancer and servers
- Private subnets x.x.10.0/24 and x.x.11.0/24: RDS, no internet route
- Internet gateway; no NAT gateway, because servers have public IPs for outbound traffic

**Security groups**
- Load balancer: 80/443 from anywhere; outbound only port 80 into the VPC
- Servers: port 80 only from the load balancer; port 22 only from `ssh_allowed_cidrs` (none by default)
- RDS: 3306 only from the servers

**Servers:** EC2 with the latest Canonical Ubuntu 22.04 AMI, encrypted root disk, IMDSv2 required. An IAM role allows CloudWatch metrics and logs only.

**Load balancer:** ALB with an HTTP listener. When `certificate_arn` is set, it adds an HTTPS listener (TLS 1.3 policy) and HTTP redirects to HTTPS. Deletion protection is on in production.

**Database:** RDS MySQL 8.0, gp3, encrypted, not publicly accessible, with a custom parameter group (`max_connections` 100, or 500 in production). Production adds Multi-AZ, deletion protection and a final snapshot on destroy.

## Google Cloud

**Network**
- Custom VPC with one subnet (`subnet_cidr`, default 10.1.0.0/16) and Private Google Access
- Cloud Router + Cloud NAT: servers have no public IPs, so NAT gives them outbound access
- Private services access (VPC peering with `servicenetworking.googleapis.com`), so Cloud SQL has a private IP in the VPC

**Firewall**
- Port 80 to servers only from Google's load balancer and health-check ranges (130.211.0.0/22, 35.191.0.0/16)
- Port 22 from `ssh_source_ranges`, default Google IAP (35.235.240.0/20)

**Servers:** an instance template (Shielded VM with Secure Boot, project-wide SSH keys blocked, logging/monitoring scopes only) and a zonal managed instance group. Auto-healing recreates a server if its HTTP health check fails, after a 10-minute grace period for the first boot.

**Load balancer:** global external Application Load Balancer (`EXTERNAL_MANAGED`): global IP → forwarding rule → target HTTP proxy → URL map → backend service → instance group.

**Database:** Cloud SQL MySQL 8.0, Enterprise edition, private IP only, TLS required. Production is REGIONAL (HA standby in a second zone) with binary logging, which enables point-in-time recovery.

## Linode

**Firewall:** inbound default DROP, allowing 80/443 from anywhere and 22 from `ssh_allowed_cidrs`; outbound ACCEPT.

**Servers:** Linode instances, Ubuntu 22.04, with a private IP. The bootstrap script is delivered through the Metadata service, so the region must support it. Root password is random; add SSH keys with `authorized_keys`.

**Load balancer:** production only. A NodeBalancer on port 80 with HTTP health checks and cookie stickiness, sending traffic to the servers' private IPs.

**Database:** Linode Managed MySQL 8. Linode generates the admin credentials, and WordPress connects with them over TLS. `linode_database_access_controls` limits connections to the servers' public IPs. Production runs a 3-node cluster with automatic failover. Backups are managed by Linode and their retention isn't configurable.

## Server bootstrap

Every server runs `infra/modules/shared/wordpress-init.sh.tftpl` on first boot. It's rendered by `templatefile()` with the database details for that cloud. The script:

1. exits immediately if WordPress is already installed (GCP reruns startup scripts on every boot)
2. installs nginx and PHP-FPM 8.5 (from `ppa:ondrej/php`, since Ubuntu 22.04 ships 8.1)
3. writes database credentials to `/root/.wp-db.cnf` (mode 600)
4. waits up to 15 minutes for the database, then creates the WordPress database if it doesn't exist
5. downloads WordPress (`latest` or a pinned version)
6. writes `wp-config.php` with unique salts from api.wordpress.org, and TLS client flags where the database requires them
7. configures nginx (WordPress permalinks, blocks dotfiles and `wp-config.php`, 64 MB uploads) and starts nginx and PHP-FPM

Passwords are written using quoted heredocs and escaped for PHP and MySQL option files, so special characters are safe. `scripts/check-bootstrap.sh` tests this.

## Environments

| | dev | staging | production |
|---|---|---|---|
| Servers | 1 | 1 | 2 |
| Database HA | no | no | Multi-AZ / regional / 3-node |
| Backups | 7 | 7 | 30 (AWS, GCP) |
| Deletion protection | no | no | database (all), load balancer (AWS) |
| SSH | closed by default | closed by default | closed by default |

## What's not built yet

These are deliberate gaps, so you can plan around them:

- **Auto-scaling:** server counts are fixed per environment.
- **Shared media storage:** with 2 servers, uploads land on whichever server handled the request. Production needs shared storage (S3 or GCS media offload plugin, EFS or Filestore) before real use.
- **HTTPS on GCP and Linode:** needs a domain. On GCP, add a Google-managed certificate and HTTPS proxy; on Linode, add NodeBalancer TLS or certbot.
- **Monitoring and alerts:** no CloudWatch alarms, Cloud Monitoring alert policies or Linode alerts are defined.
- **Secrets manager:** passwords pass through `TF_VAR_db_password` and are stored in state. Use a remote backend with encryption, or OpenTofu state encryption.
- **Servers in private subnets on AWS:** would need NAT gateways (about $32/month each).
