# EC2 Access to S3 with Terraform

A Terraform project that provisions an **Amazon EC2** instance, an **S3 bucket**, a **TLS SSH key pair**, and an **IAM role + instance profile** allowing the EC2 instance to access S3 without storing static AWS keys on the instance.

## Project Structure

```text
.
├── iam.tf                   # Provider, IAM role/profile, S3 bucket, SG, key pair, and EC2 instance
├── variables.tf             # Configurable region, AMI, instance type, and SSH CIDR
├── outputs.tf               # Exposes VPC ID, bucket name, EC2 public IP and DNS
├── assumerolepolicy.json    # Trust policy allowing ec2.amazonaws.com to assume the role
└── policys3bucket.json      # IAM policy granting S3 permissions
```

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) (`>= 1.0`)
- AWS CLI configured with credentials (`aws configure` or `AWS_PROFILE`)

## Quick Start

```bash
git clone https://github.com/AHMEDBEL529/ec2-access-s3-tf.git
cd ec2-access-s3-tf

terraform init
terraform plan -var="ssh_allowed_cidr=$(curl -s https://checkip.amazonaws.com)/32"
terraform apply -var="ssh_allowed_cidr=$(curl -s https://checkip.amazonaws.com)/32"
```

## Verify Access from EC2

```bash
EC2_DNS=$(terraform output -raw ec2_public_dns)
BUCKET_NAME=$(terraform output -raw s3_bucket_name)

ssh -i ec2-key.pem "ec2-user@${EC2_DNS}"
# On the EC2 instance:
aws s3 ls "s3://${BUCKET_NAME}"
```

## Clean Up

Destroy all provisioned AWS resources when finished to avoid ongoing charges:

```bash
terraform destroy
```

## Security Notes

- `policys3bucket.json` currently grants `s3:*` on `*` for demonstration purposes. In production, scope `Resource` to the specific bucket ARN and restrict `Action` to least-privilege operations (e.g. `s3:ListBucket`, `s3:GetObject`, `s3:PutObject`).
- Always pass your own IP CIDR via `-var="ssh_allowed_cidr=<your-ip>/32"` instead of leaving SSH open to `0.0.0.0/0`.
- `ec2-key.pem` is generated locally with `0400` permissions and ignored by `.gitignore`.
