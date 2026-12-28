# GroceryMate infrastructure (Terraform)

Creates the complete AWS environment for GroceryMate in `eu-central-1`.

```
Internet -> ALB (port 80) -> EC2 with Docker (port 5000) -> RDS PostgreSQL (port 5432)
            public subnets   public subnet                  private subnets
                                   |
                                   +--> S3 avatars --> Lambda avatar check
                                   +--> Parameter Store (configuration)
```

| File | Content |
| --- | --- |
| `versions.tf` | Terraform and provider versions, region, default tags |
| `variables.tf` | Input values |
| `network.tf` | VPC, 2 public and 2 private subnets in 2 AZs, Internet Gateway, route tables |
| `security.tf` | Security groups: each layer accepts traffic only from the layer before it |
| `database.tf` | RDS PostgreSQL, private and encrypted |
| `compute.tf` | EC2 instance and SSH key |
| `user_data.sh.tftpl` | First boot: installs Docker, loads the data, starts the app |
| `loadbalancer.tf` | Load balancer, target group with health check on `/health`, listener |
| `storage.tf` | Private S3 bucket for avatars: encrypted, versioned, lifecycle rule |
| `iam.tf` | IAM role for EC2: avatars and app configuration only |
| `parameters.tf` | Configuration values in Parameter Store |
| `lambda.tf`, `lambda/` | Function that checks each uploaded avatar, with its own IAM role |
| `practice/hello-api/` | Separate exercise: Hello World with API Gateway and Lambda |
| `outputs.tf` | App URL, SSH command, database endpoint |

## Usage

```bash
aws sso login --profile grocery
export AWS_PROFILE=grocery
cp terraform.tfvars.example terraform.tfvars   # enter your own IP
terraform init
terraform plan -out=grocery.tfplan
terraform apply grocery.tfplan
aws s3 cp ../backend/avatar/user_default.png "s3://$(terraform output -raw avatar_bucket)/avatars/user_default.png"
terraform destroy                              # stops the costs
```

## Security notes

- The database has no public address and accepts connections only from the EC2 instance.
- SSH is limited to one IP address.
- Database password and JWT secret are generated and never committed. They are stored in the Terraform state and in the EC2 user data. Moving them to Secrets Manager is the next step.
- Never commit `*.tfstate`, `*.tfplan` or `terraform.tfvars`. Do commit `.terraform.lock.hcl`.
- Traffic to the load balancer is HTTP only. HTTPS with ACM follows later.
