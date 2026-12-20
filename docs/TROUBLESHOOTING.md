# Troubleshooting Guide

## Common Issues and Solutions

### OpenTofu Issues

Run `tofu` commands inside the stack you deployed (`infra/stacks/aws`, `gcp` or `linode`), after `tofu workspace select <env>`. `scripts/deploy.sh` does both for you.

#### Issue: "Provider configuration error"
**Problem**: OpenTofu cannot authenticate with the cloud provider

**Solution**:
```bash
# AWS
aws configure
aws sts get-caller-identity  # Test connection

# GCP
gcloud auth application-default login
export GCP_PROJECT_ID=YOUR_PROJECT_ID   # deploy.sh passes it on as TF_VAR_project_id

# Linode
export LINODE_TOKEN="your-token"
curl -H "Authorization: Bearer $LINODE_TOKEN" https://api.linode.com/v4/
```

#### Issue: "Backend initialization failed"
**Problem**: Local or remote state backend issues

**Solution**:
```bash
# Remove the provider/plugin cache only. Do NOT delete terraform.tfstate or
# terraform.tfstate.d/: that is the record of what is deployed.
rm -rf .terraform/
tofu init

# After changing the backend block, move existing state across
tofu init -migrate-state

# For an S3/GCS backend, check the bucket exists and you can reach it
aws s3 ls s3://your-bucket-name/
```

#### Issue: "Resource already exists"
**Problem**: Attempting to create resource that already exists

**Solution**:
```bash
# Import the existing resource into state (resources live inside the module)
tofu import -var-file=../../environments/dev/aws.tfvars \
  'module.aws.aws_instance.wordpress[0]' i-1234567890

# Usually it means two workspaces/environments share a name: check you are in
# the right one
tofu workspace show
```

#### Issue: "Invalid or missing provider configuration"
**Problem**: Provider block missing or incorrect

**Solution**:
```bash
# From the project root: format, validate and unit-test every stack
make check

# Re-download providers matching the lock file
tofu init -upgrade=false
```

### Deployment Issues

#### Issue: Instance fails to boot
**Problem**: User data script errors or configuration issues

**Solution**:
```bash
# Check instance status
aws ec2 describe-instances --instance-ids i-xxxxxx

# View system logs
aws ec2 get-console-output --instance-id i-xxxxxx

# Bootstrap script output (Ubuntu images log in as "ubuntu")
#   AWS, Linode:  /var/log/cloud-init-output.log
#   GCP:          sudo journalctl -u google-startup-scripts.service
ssh ubuntu@instance-ip
sudo tail -f /var/log/cloud-init-output.log

# GCP servers have no public IP; SSH through IAP
gcloud compute ssh INSTANCE --zone us-central1-a --tunnel-through-iap
```

The bootstrap script waits up to 15 minutes for the database ("Waiting for
database (attempt N/90)"). If it gives up: on AWS check the RDS security group,
on GCP check the Service Networking peering exists, and on Linode check the
database's access controls list the server's public IP.

#### Issue: WordPress installation fails
**Problem**: Database connectivity or configuration error

**Solution**:
```bash
# SSH into instance
ssh -i key.pem ubuntu@instance-ip

# Check nginx and PHP-FPM
sudo systemctl status nginx php8.5-fpm
sudo nginx -t

# Check error logs
sudo tail -f /var/log/nginx/wordpress-error.log /var/log/php8.5-fpm.log

# Test the database connection with the credentials the bootstrap script used
sudo mysql --defaults-extra-file=/root/.wp-db.cnf -e "SHOW DATABASES"

# Check wp-config.php
sudo cat /var/www/html/wp-config.php | grep "DB_"
```

#### Issue: Load balancer returns 503 Service Unavailable
**Problem**: Backend instances not healthy

**Solution**:
```bash
# Check target group health (AWS)
aws elbv2 describe-target-health --target-group-arn arn:aws:elasticloadbalancing:...

# SSH to instance and verify nginx answers locally
sudo systemctl status nginx php8.5-fpm
curl -sI http://localhost/

# Check security groups allow traffic
aws ec2 describe-security-groups --group-ids sg-xxxxx

# Test from instance
curl http://localhost:80
```

### Database Issues

#### Issue: "Can't connect to MySQL server"
**Problem**: Database instance not accessible

**Solution**:
```bash
# Check RDS status (AWS)
aws rds describe-db-instances --db-instance-identifier db-name

# Verify security group allows 3306
aws ec2 describe-security-groups --group-ids sg-rds-xxxxx

# Test from instance
mysql -h endpoint -u admin -p -e "SELECT 1;"

# Check database logs
aws rds describe-db-log-files --db-instance-identifier db-name
```

#### Issue: "Too many connections"
**Problem**: Database connection limit exceeded

**Solution**:
```hcl
# max_connections is set per environment (100, or 500 in production) in
# infra/modules/aws/rds.tf, infra/modules/gcp/cloudsql.tf.
# Change the value there, then:
scripts/deploy.sh aws production
```

#### Issue: RDS backup failed
**Problem**: Backup window conflict or insufficient storage

**Solution**:
```bash
# Check backup window
aws rds describe-db-instances \
  --query 'DBInstances[].BackupRetentionPeriod' \

# Increase storage
aws rds modify-db-instance \
  --db-instance-identifier db-name \
  --allocated-storage 100 \
  --apply-immediately
```

### Network Issues

#### Issue: Cannot reach WordPress at load balancer DNS
**Problem**: Load balancer not routing to instances

**Solution**:
```bash
# Check load balancer status
aws elbv2 describe-load-balancers

# Check DNS resolution
nslookup load-balancer-dns.elb.amazonaws.com
dig load-balancer-dns.elb.amazonaws.com

# Test from bastion host
curl -v http://load-balancer-dns:80

# Check security groups
aws ec2 describe-security-groups
```

#### Issue: Cross-cloud connectivity issues
**Problem**: Instances cannot communicate between clouds

**Solution**:
```bash
# This is expected - different cloud networks don't interconnect
# Use separate deployments for each cloud or:
# - Set up VPN between clouds
# - Use cloud interconnect services
# - Ensure DNS resolution works for cloud-to-cloud calls
```

### AWS-Specific Issues

#### Issue: "UnauthorizedOperation"
**Problem**: IAM permissions insufficient

**Solution**:
```bash
# Verify IAM user has required policies
aws iam list-user-policies --user-name tofu-deployer

# Check specific service permissions
aws iam get-user-policy --user-name tofu-deployer --policy-name policy-name
```

#### Issue: "VpcLimitExceeded"
**Problem**: AWS account limit reached

**Solution**:
```bash
# Request limit increase via AWS Support Console
# Or delete unused VPCs
aws ec2 describe-vpcs

# Destroy an environment you no longer need
scripts/deploy.sh aws dev destroy
```

#### Issue: "InsufficientInstanceCapacity"
**Problem**: Instance type not available in zone

**Solution**:
```hcl
# Try different instance type
variable "instance_type" {
  default = "t3.small"  # Change from t3.micro
}

# Or different region
variable "region_aws" {
  default = "us-west-2"  # Try different AZ
}
```

### GCP-Specific Issues

#### Issue: "Permission denied" errors
**Problem**: Service account lacks required roles

**Solution**:
```bash
# Verify service account has roles
gcloud projects get-iam-policy PROJECT_ID

# Grant required roles
gcloud projects add-iam-policy-binding PROJECT_ID \
  --member=serviceAccount:SA_EMAIL \
  --role=roles/compute.admin

# Test credentials
gcloud compute instances list
```

#### Issue: "Quota exceeded for quota metric"
**Problem**: Project quota reached

**Solution**:
```bash
# Check quotas
gcloud compute project-info describe --project=PROJECT_ID

# Request quota increase in Console
# Quotas → Compute Engine → Request increased quota

# Alternative: reduce instance count
# Or deploy across multiple projects
```

#### Issue: "Cloud SQL not accessible"
**Problem**: Database proxy or IAM issues

**Solution**:
```bash
# Verify Cloud SQL instance running
gcloud sql instances list

# Check Compute Engine service account permissions
gcloud projects get-iam-policy PROJECT_ID

# Test connection
gcloud sql connect INSTANCE_NAME

# Check Cloud SQL Proxy
gcloud compute ssh INSTANCE_NAME
/cloud_sql_proxy -instances=PROJECT:REGION:INSTANCE -dir=/cloudsql
```

### Linode-Specific Issues

#### Issue: "Authentication failed"
**Problem**: Invalid Linode token

**Solution**:
```bash
# Verify token
export LINODE_TOKEN="your-token"
curl -H "Authorization: Bearer $LINODE_TOKEN" \
  https://api.linode.com/v4/account

# Generate new token
# Linode Dashboard → Account → API Tokens → Create Token
```

#### Issue: "Rate limit exceeded"
**Problem**: Too many API calls

**Solution**:
```bash
# Wait before retrying
sleep 60

# Reduce parallelism
tofu apply -parallelism=1 -var-file=../../environments/dev/linode.tfvars

# Check Linode status page
# https://status.linode.com/
```

### Security Issues

#### Issue: "Can't access WordPress admin"
**Problem**: Login issues

**Solution**:
```bash
# SSH to instance
ssh ubuntu@instance-ip

# Reset WordPress password
cd /var/www/html
wp user update 1 --prompt=user_pass

# Or directly in database
mysql -u admin -p wordpress
UPDATE wp_users SET user_pass=MD5('newpassword') WHERE ID=1;
```

#### Issue: "SSL certificate error"
**Problem**: HTTPS not configured

**Solution**:
```bash
# AWS: request an ACM certificate for your domain, then set certificate_arn in
#      infra/environments/<env>/aws.tfvars. HTTP then redirects to HTTPS.
# GCP / Linode: HTTPS is not built in yet. On a single Linode server you can
#      add certbot to infra/modules/shared/wordpress-init.sh.tftpl:
apt-get install -y certbot python3-certbot-nginx
certbot --nginx -d yourdomain.com --non-interactive --agree-tos -m admin@example.com
```

#### Issue: "CORS errors"
**Problem**: Cross-origin requests blocked

**Solution**:
```bash
# Add to wp-config.php
define('ALLOW_UNFILTERED_UPLOADS', true);

# Or set the header in nginx: add inside the server block of
# /etc/nginx/sites-available/wordpress, then: sudo nginx -t && sudo systemctl reload nginx
add_header Access-Control-Allow-Origin "https://your-other-site.example";
```

## Performance Issues

#### Issue: "High database latency"
**Problem**: Database performance degraded

**Solution**:
```bash
# Check slow query log
mysql> SELECT * FROM mysql.slow_log;

# Check query counts
SHOW PROCESSLIST;

# Optimize tables
OPTIMIZE TABLE wp_posts;
OPTIMIZE TABLE wp_comments;

# Add indexes if needed
ALTER TABLE wp_posts ADD INDEX post_type_index (post_type);
```

#### Issue: "PHP-FPM using too much memory"
**Problem**: Too many PHP worker processes for the server size

**Solution**:
```bash
# Fewer workers: edit the pool, e.g. pm.max_children = 5 on a 1 GB server
sudo nano /etc/php/8.5/fpm/pool.d/www.conf

# Lower per-request limits (the bootstrap script sets 256M / 120s here)
sudo nano /etc/php/8.5/fpm/conf.d/99-wordpress.ini

sudo systemctl restart php8.5-fpm
```

#### Issue: "Disk space running out"
**Problem**: Storage full

**Solution**:
```bash
# Check disk usage
df -h
du -sh /var/www/html/*

# Clean WordPress cache/logs
rm -rf /var/www/html/wp-content/cache/*
rm -f /var/log/nginx/*.log.*

# Or increase volume
# AWS: Modify EBS volume
# GCP: Resize persistent disk
# Linode: Resize disk
```

## Cleanup and Debugging

### Enable Debug Logging
```bash
# OpenTofu debug (OpenTofu reads the same TF_LOG variables)
export TF_LOG=DEBUG
export TF_LOG_PATH=tofu.log
tofu apply -var-file=../../environments/dev/aws.tfvars

# WordPress debug
ssh ubuntu@instance-ip
sudo nano /var/www/html/wp-config.php
# Add: define('WP_DEBUG', true);
```

### Monitor Logs
```bash
# AWS CloudWatch
aws logs tail /aws/ec2/wordpress --follow

# GCP Cloud Logging
gcloud logging read "resource.type=gce_instance" --limit 50 --follow

# System logs
ssh ubuntu@instance-ip
sudo tail -f /var/log/syslog
```

### Resource Cleanup
```bash
# List all resources in this workspace
tofu state list

# Stop managing a resource without deleting it
tofu state rm 'module.aws.aws_instance.wordpress[0]'

# Clean up an old deployment
scripts/deploy.sh aws dev destroy
```

## Getting Help

### Resources
- [OpenTofu Docs](https://opentofu.org/docs/)
- [AWS Docs](https://docs.aws.amazon.com/)
- [GCP Docs](https://cloud.google.com/docs)
- [Linode Docs](https://www.linode.com/docs/)
- [WordPress Codex](https://codex.wordpress.org/)

### Support Channels
- OpenTofu community: https://opentofu.org/slack/
- AWS Support: https://console.aws.amazon.com/support/
- GCP Support: https://cloud.google.com/support
- Linode Support: https://www.linode.com/support/

### Collecting Diagnostic Information
```bash
# Collect state (review it first: it contains database passwords)
tofu show > tofu_state.txt

# Collect outputs
tofu output > outputs.txt

# Collect logs
tar -czf logs.tar.gz /var/log/

# Create support bundle
tar -czf support_bundle.tar.gz tofu_state.txt outputs.txt /var/log/
```

---

**Last Updated**: December 2026

For more help, refer to [GETTING_STARTED.md](GETTING_STARTED.md) and [ARCHITECTURE.md](ARCHITECTURE.md)
