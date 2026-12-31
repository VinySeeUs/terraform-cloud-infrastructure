# Google Cloud infrastructure with Terraform

[Versão em português](README.pt-BR.md)

A network, virtual machines, storage and permissions on Google Cloud, described as code. The same modules build two environments: a very small one for development and a more complete example of production.

> **Status: validated, not deployed.** The code was checked, tested and planned on a computer, without a Google account. No resource was created in the cloud, so behavior that only appears in a real deployment has not been verified.

## Architecture

```mermaid
flowchart LR
  admin([Administrator]) -->|SSH, after Google login| iap[Identity-Aware Proxy]
  visitor([Visitor]) -->|port 80, only allowed addresses| web
  subgraph vpc [VPC, production example]
    subgraph public [Public subnet]
      web[Web VM<br>nginx]
    end
    subgraph private [Private subnet]
      app[App VM<br>no internet address]
    end
    nat[Cloud NAT]
  end
  iap --> web & app
  web -->|port 8080| app
  app -->|updates only| nat --> internet([Internet])
  web & app -->|read only| bucket[(Private bucket)]
  web & app -->|CPU| alert[Cloud Monitoring<br>e-mail alert]
```

| Module | What it creates |
| --- | --- |
| `networking` | VPC, public and private subnets, firewall rules and, if wanted, Cloud NAT |
| `compute` | One VM, with optional internet address and daily disk copies |
| `storage` | A private bucket that keeps old versions of the files |
| `iam` | The identity of the VMs, which can only write logs |
| `monitoring` | An e-mail alert for high CPU |

| | `dev` | `prod` |
| --- | --- | --- |
| VMs | 1 private `e2-micro` | 1 public and 1 private `e2-small` |
| Way out to the internet | None | Cloud NAT |
| Daily disk copies | No | Kept for 7 days |
| Protection against deletion | No | Yes |
| CPU alert | No | Yes, when an e-mail is given |
| Old versions of files | 7 days | 90 days |
| Resources in the plan | 13 | 26 |

The app VM is ready to receive an application, but none is installed on it.

## Check it, with no account and no cost

You need Docker and Bash (on Windows, Git Bash).

```bash
bash scripts/check.sh
```

It checks the format, validates every folder, runs 12 tests and plans the three configurations. The plan runs **with no network and a fake credential**, on a copy of the project, so it cannot create anything. The last output is in [docs/check-output.txt](docs/check-output.txt).

The tests were also checked: opening SSH to everyone, exposing the app to every VM, letting the bucket become public, giving the VM an internet address and turning off secure boot were each tried on a copy, and all five were caught.

## Create it for real

**This can cost money, mainly `prod`**: NAT, fixed addresses, VMs, disk copies and traffic logs are paid. Estimate it first with the [Google Cloud calculator](https://cloud.google.com/products/calculator) and set a budget alert. `dev` was designed around the free tier, which covers one `e2-micro` per billing account in some US regions. If you already use one, the second is paid.

You need [Terraform](https://developer.hashicorp.com/terraform/install) 1.10 or newer, the [gcloud CLI](https://cloud.google.com/sdk/docs/install) and a project with billing.

**1. Sign in.** No key file is needed:

```bash
gcloud auth application-default login
```

**2. Create the state bucket**, only once:

```bash
cd bootstrap
terraform init
terraform apply -var project_id=YOUR_PROJECT
```

**3. Create an environment:**

```bash
cd ../environments/dev
cp terraform.tfvars.example terraform.tfvars      # your project and your account
cp gcs.tfbackend.example gcs.tfbackend            # the name of the state bucket
terraform init -backend-config=gcs.tfbackend
terraform plan -out=dev.tfplan                    # read it before going on
terraform apply dev.tfplan
```

**4. Look at what exists:**

```bash
terraform output
terraform state list
gcloud compute instances list
gcloud compute firewall-rules list
```

**5. Remove it:**

```bash
terraform plan -destroy     # shows what will be deleted
terraform destroy
```

`prod` refuses this on purpose. First set `deletion_protection = false` in both VMs and run `terraform apply`. A bucket with files must also be emptied first, including old versions. Disk copies already made are kept and still cost money: see them with `gcloud compute snapshots list`. The state bucket is protected too, because losing it means losing track of everything.

## How it works

**Why Terraform.** The code says how the infrastructure should be, and Terraform works out what is missing. Changes can be reviewed before they happen, and an environment can be rebuilt the same way.

**Modules.** A module is a folder with inputs (`variables.tf`), resources (`main.tf`) and results (`outputs.tf`). `dev` and `prod` call the same modules with different values, so a fix reaches both.

**State.** Terraform records what it created in a file called state. Here it stays in a bucket, so a team shares the same one, and old versions allow recovery. It can contain sensitive data, so few people should be able to read it.

**Locking.** If two people applied changes at once, one could overwrite the record of the other. The GCS backend locks the state during each change, and the second person gets an error instead.

**Names and labels.** Names follow `project-environment-role`, such as `portfolio-dev-app`. Every resource that accepts labels gets `project`, `environment` and `managed_by`, useful to separate costs.

## Security

- No key, password or project ID in the code. `.gitignore` leaves out the real values, the state and credential files.
- SSH only through Identity-Aware Proxy, and only for the people listed in `admin_members`, on each VM.
- Port 80 stays closed until `web_source_ranges` says who can use it. The example site has no HTTPS: a real one should use a load balancer with a certificate.
- The VMs have their own identity, which writes logs and reads one bucket. Basic roles such as Editor are refused.
- The bucket cannot become public, even by mistake.
- Trivy, on December 31, 2026: no high or critical finding. The medium and low ones were accepted: they ask for traffic logs on every subnet and customer-managed encryption keys, which add cost (Google already encrypts the data), and for changes to default firewall rules and to Google API access from the public subnet, which this design does not need.

## Troubleshooting

| Message | What to do |
| --- | --- |
| `could not find default credentials` | Run `gcloud auth application-default login` |
| `Backend initialization required` | Run `terraform init -backend-config=gcs.tfbackend` |
| `Error acquiring the state lock` | Someone is applying a change: wait. Only if you are sure nobody is, use `terraform force-unlock ID` |
| `API has not been used in project` | Run `bootstrap` first and wait a few minutes |
| `Error 403` | Your account lacks a permission in the project |
| `Error 409: already exists` | The name is taken. Change `name`, or bring the resource in with `terraform import` |
| SSH through IAP does not open | Check if you are in `admin_members`. Outside the project, you also need permission to view VMs |
| A private VM cannot install packages | Expected in `dev`, which has no NAT |
| Plan shows changes you did not make | Someone changed it by hand. Decide which version is right before applying |
