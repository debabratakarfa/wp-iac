# Testing

Nothing here needs a cloud account. Each level catches problems the previous one can't.

| Level | Command | Needs | Catches |
|---|---|---|---|
| 1. Static | `make check` | OpenTofu | Syntax, types, wrong provider arguments, broken environment logic, bootstrap script errors |
| 2. Lint and security | `make lint` | Docker | Provider-specific mistakes, risky security settings |
| 3. AWS emulator | `make floci` | Docker | Whether the AWS module really applies, and resources wire together |
| 4. Real deploy | `scripts/deploy.sh <cloud> dev` | Cloud account, money | Everything, including whether WordPress loads |

Run all three local levels with `make all`.

## 1. `make check`

Runs, in order:

- **`tofu fmt -check`**: code formatting. Run `make fmt` to fix it.
- **`tofu validate`**: on all three stacks and the Floci config. It checks every resource argument against the real provider schema.
- **`tofu test`**: unit tests in `infra/stacks/<cloud>/tests/`. They use `mock_provider`, so the AWS, Google and Linode providers are replaced with fakes and no credentials are needed. They check things like:
  - dev runs 1 server, production runs 2
  - production databases are Multi-AZ, regional, or 3-node, with 30 backups
  - setting `certificate_arn` switches the AWS URL to `https://`
  - an unknown environment or a short password is rejected
- **`scripts/check-bootstrap.sh`**: renders the shared bootstrap script the way OpenTofu does, using a password full of quotes, `$` and backslashes. It then checks the script with `bash -n`, checks that the password is escaped correctly for PHP and MySQL, and runs shellcheck when Docker is available.

Run a single stack's tests:

```bash
cd infra/stacks/aws
tofu init -backend=false
tofu test
```

### Writing a test

Tests are `*.tftest.hcl` files. Each `run` block plans or applies the stack with some variables and checks assertions:

```hcl
run "staging_has_one_server" {
  command   = plan
  variables { environment = "staging" }

  assert {
    condition     = module.aws.instance_count == 1
    error_message = "staging should run one server"
  }
}
```

Mocks make up random strings for computed values such as IDs and ARNs. When a provider checks the format of one (an ARN, a GCP resource path, a numeric Linode ID), give it a realistic default in the test's `mock_provider` block. The existing tests show how.

## 2. `make lint`

- **tflint** catches things `validate` doesn't, such as unused variables and missing version constraints.
- **Trivy** scans for HIGH and CRITICAL security misconfigurations, and fails the build if it finds any. Accepted risks are marked with `#trivy:ignore:<ID>` and a comment explaining why. There are currently four, all in the AWS module.

## 3. `make floci`

[Floci](https://github.com/floci-io/floci) is a free, open-source AWS emulator. `scripts/test-floci.sh`:

1. starts the `floci/floci` container on port 4566, if it isn't already running
2. applies `infra/tests/floci/main.tf`, which calls the AWS module with the provider pointed at `localhost:4566`
3. checks the outputs and lists the containers Floci started for the EC2 instance and the RDS database
4. destroys everything and stops Floci

Keep it running to look around:

```bash
FLOCI_KEEP=1 make floci
aws --endpoint-url http://localhost:4566 ec2 describe-instances   # AWS CLI, any dummy credentials
docker rm -f floci floci-aws-ui   # when you're done (run tofu destroy in infra/tests/floci first)
```

### Opening WordPress in the browser

Floci runs the EC2 instance as an `ubuntu:24.04` container (the test passes `ami_id = "ami-ubuntu2404-amd64"`) and runs the real bootstrap script in it. Installing packages takes about 3–5 minutes after `apply`. Follow it with:

```bash
C=$(docker ps --filter name=floci-aws-ec2 --format '{{.Names}}')
docker exec $C tail -f /var/log/cloud-init-output.log   # wait for "WordPress bootstrap completed."
```

Then open the server directly (the ALB URL in the outputs is not routable locally):

```bash
docker inspect $C --format '{{.NetworkSettings.Networks.bridge.IPAddress}}'   # open http://<that IP>/
open "http://$C.orb.local/"                                                     # OrbStack only
```

You should see the WordPress installation page, which means nginx, PHP-FPM and the RDS (MySQL) connection all work. Container IPs are reachable from macOS with OrbStack. With Docker Desktop they aren't: use `docker exec $C curl -sI localhost` instead.

What Floci proves: all 23 AWS resources create, in the right order, with valid references; RDS starts a real MySQL 8 container; the bootstrap script installs WordPress and connects to that database.

What it doesn't prove: security groups aren't enforced, the ALB doesn't route traffic, and the "instance" is a container without systemd, so the real Ubuntu AMI, cloud-init and service startup on boot aren't tested. The Canonical AMI lookup is skipped by passing a fixed `ami_id`.

Floci only emulates AWS. There is no equivalent emulator for Google Cloud or Linode, so for those two the mock-provider tests are the local safety net.

## 4. Real deploy

The only full end-to-end test is deploying `dev` to a real account, opening the URL, and destroying it again:

```bash
scripts/deploy.sh aws dev
scripts/deploy.sh aws dev output
scripts/deploy.sh aws dev destroy
```

A dev environment costs well under a dollar for an hour of testing on any of the three clouds.
