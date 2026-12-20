# Getting Started

## 1. Install the tools

You need OpenTofu, plus the CLI for each cloud you deploy to. The cloud CLIs are used for logging in and checking resources; OpenTofu does the deploying.

```bash
# macOS
brew install opentofu
brew install awscli                 # AWS
brew install --cask google-cloud-sdk   # GCP
pipx install linode-cli             # Linode (optional)
```

On Linux, see [OpenTofu's install guide](https://opentofu.org/docs/intro/install/). Check it works:

```bash
tofu version    # 1.8 or later
```

Docker is optional. It's used only by `make lint` and `make floci` (see [TESTING.md](TESTING.md)).

## 2. Set up credentials

You only need credentials for the cloud you deploy to.

### AWS

Any normal AWS credential setup works:

```bash
aws configure            # or: aws sso login --profile my-profile
export AWS_PROFILE=my-profile   # if you use named profiles
```

The credentials need rights to create VPCs, EC2, ELB, RDS and IAM roles.

### Google Cloud

```bash
gcloud auth application-default login
export GCP_PROJECT_ID=my-project

# Turn on the APIs the stack uses (once per project)
gcloud services enable compute.googleapis.com sqladmin.googleapis.com \
  servicenetworking.googleapis.com --project "$GCP_PROJECT_ID"
```

### Linode

Create a token at Cloud Manager → Profile → API Tokens, with read/write access to Linodes, Firewalls, Databases and NodeBalancers:

```bash
export LINODE_TOKEN=your-token
```

### Database password (AWS and GCP)

```bash
export TF_VAR_db_password="$(openssl rand -base64 24)"
```

Keep it somewhere safe, such as a password manager. If you don't set it, `deploy.sh` asks for it. Linode generates its own database credentials.

## 3. Review the environment settings

Each environment has one small file per cloud in `infra/environments/<env>/`. Sizes (instance types, counts, database plans) come from the environment name and are set in `infra/stacks/<cloud>/main.tf`.

Things you may want to set in, for example, `infra/environments/dev/aws.tfvars`:

```hcl
region            = "us-east-1"
ssh_allowed_cidrs = ["203.0.113.10/32"]   # your IP, if you want SSH
certificate_arn   = ""                    # ACM certificate ARN for HTTPS
```

For Linode, add your SSH public key to `authorized_keys` if you want to log in to the servers.

## 4. Test locally first (optional but recommended)

```bash
make check     # no cloud account needed
```

## 5. Deploy

```bash
scripts/deploy.sh aws dev           # or: gcp dev, linode dev
```

The script:

1. runs `tofu init` in `infra/stacks/<cloud>`
2. selects (or creates) the workspace for the environment, so each environment has its own state
3. shows the plan and asks you to type `yes`
4. applies it and prints the outputs

To only see what would change:

```bash
scripts/deploy.sh aws dev plan
```

## 6. Open WordPress

```bash
scripts/deploy.sh aws dev output
```

Open `wordpress_url` in a browser. The servers need about 5-10 minutes after they boot to install packages and WordPress; until then the load balancer returns 502/503.

The database connection is already configured, so the WordPress wizard only asks for the site title and an admin account.

## 7. Move up to staging and production

```bash
scripts/deploy.sh aws staging
scripts/deploy.sh aws production
```

Before production:

- Use a different, strong `TF_VAR_db_password` for each environment.
- Set `certificate_arn` on AWS so the site is served over HTTPS.
- Move state to a remote backend (see the comments in `infra/stacks/<cloud>/versions.tf`).
- Production has deletion protection on the database (all clouds) and the load balancer (AWS). `deploy.sh ... destroy` will fail until you turn it off.

## Tear down

```bash
scripts/deploy.sh aws dev destroy
```

This deletes the servers and the database, including its data. Production takes a final RDS snapshot first.

## Common commands

Run these inside `infra/stacks/<cloud>` after `tofu workspace select <env>`:

```bash
tofu plan    -var-file=../../environments/dev/aws.tfvars
tofu apply   -var-file=../../environments/dev/aws.tfvars
tofu output
tofu state list
tofu workspace list
tofu test                  # this stack's unit tests
```

## Checking what was created

```bash
# AWS
aws ec2 describe-instances --filters "Name=tag:Project,Values=TrueWordPress" \
  --query 'Reservations[].Instances[].[InstanceId,State.Name,PublicIpAddress]' --output table
aws elbv2 describe-target-health --target-group-arn <arn>

# GCP
gcloud compute instance-groups managed list-instances truewordpress-dev-igm --zone us-central1-a
gcloud compute backend-services get-health truewordpress-dev-backend --global

# Linode
linode-cli linodes list --tags truewordpress
linode-cli databases mysql-list
```

## Next steps

- [TESTING.md](TESTING.md): local testing in detail
- [ARCHITECTURE.md](ARCHITECTURE.md): how the pieces fit together
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md): when something doesn't work
