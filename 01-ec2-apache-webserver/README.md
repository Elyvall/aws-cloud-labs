# 🖥️ AWS Lab 01: Automated Apache Web Server on Amazon EC2

Hands-on lab deploying a public demonstration web server on **Amazon Linux 2023** using **EC2 User Data** for automated provisioning, verifying HTTP traffic flow, and performing full resource cleanup.

---

---

## ⚙️ EC2 Configuration

| Parameter | Value |
| :--- | :--- |
| **Instance Name** | `aws-clf02-apache-lab` |
| **AMI** | Amazon Linux 2023 (AWS Official) |
| **Instance Type** | `t3.micro` (Free Plan eligible) |
| **Storage** | 8 GiB `gp3` EBS root volume (`Delete on termination` enabled) |
| **Network** | Default VPC / Public Subnet (`Auto-assign public IP` enabled) |
| **Security Group** | Inbound: `TCP 80 (HTTP)` from `0.0.0.0/0` (temporary demo only) — **No SSH (TCP 22) exposed** |
| **Provisioning** | Automated via `scripts/user-data-apache.sh` |

---

## 🔍 Verification & Troubleshooting Checklist

* **Validation:** Accessed `http://<PUBLIC_IPV4>` in a browser and confirmed the custom HTML page rendered.
* **Key Diagnostic Scenarios:**
  * *Browser Timeout:* Check Public IPv4, public subnet route to Internet Gateway, and Security Group inbound TCP 80 rule.
  * *Connection Refused:* Verify Apache service status (`sudo systemctl status httpd`) and cloud-init logs (`/var/log/cloud-init-output.log`).
  * *Default Page Displayed:* Wait for the User Data script to finish writing `/var/www/html/index.html`.

---

## 🧹 Resource Cleanup & Cost Control
* Terminated the EC2 instance (`Terminate`, not `Stop`, to avoid lingering compute/storage charges).
* Verified the root EBS volume was automatically deleted.
* Confirmed no Elastic IP was allocated and removed the unused Security Group.
* Reviewed **AWS Billing & Budgets** to ensure zero unexpected charges.
