# 🔗 AWS Lab 04: Private Connectivity (VPC Peering, SSH Bastion & S3 Gateway Endpoint)

Hands-on lab connecting two isolated **Amazon VPCs** via **VPC Peering**, accessing a private EC2 instance securely through an **SSH Bastion (`ProxyJump`)** without copying private keys, and reading an object from a private **Amazon S3** bucket using a **Gateway VPC Endpoint** and a **least-privilege IAM role** — with no NAT Gateway or Internet route in the private VPC.

---

## 🏗️ Network Architecture

**Traffic Flows:**
- **SSH Admin Access:** `Local PC (Private Key)` → `Internet` → `S09-IGW-A` → `EC2-A (Bastion, Public IPv4)` → `VPC Peering (S09-Peer)` → `EC2-B (Private IPv4 only)`
- **Private S3 Access:** `EC2-B (IAM Role: S09-EC2-S3)` → `S09-RT-B (S3 Prefix List)` → `S09-S3-Gateway (Gateway Endpoint)` → `Private S3 Bucket (rapport.txt)`

| Component | VPC A (Public) | VPC B (Private) |
| :--- | :--- | :--- |
| **Region** | `us-east-2` (Ohio) | `us-east-2` (Ohio) |
| **VPC Name / CIDR** | `S09-A` (`10.90.0.0/16`) | `S09-B` (`10.91.0.0/16`) |
| **Subnet / CIDR** | `S09-A-public` (`10.90.1.0/24`) | `S09-B-private` (`10.91.1.0/24`) |
| **Internet Gateway** | `S09-IGW-A` (Attached) | None (No Internet route) |
| **Route Table** | `S09-RT-A`: `10.90.0.0/16 → local`, `0.0.0.0/0 → S09-IGW-A`, `10.91.0.0/16 → S09-Peer` | `S09-RT-B`: `10.91.0.0/16 → local`, `10.90.0.0/16 → S09-Peer`, `S3 Prefix List → S09-S3-Gateway` |
| **Security Group** | `S09-SG-A`: Inbound `TCP 22` from `My IP/32`; Outbound: All traffic | `S09-SG-B`: Inbound `TCP 22` from `10.90.1.0/24`; Outbound: All traffic |
| **EC2 Instance** | `EC2-A` (Amazon Linux 2023, Public + Private IPv4) | `EC2-B` (Amazon Linux 2023, Private IPv4 only, IAM Role `S09-EC2-S3`) |

---

## 🔐 SSH Bastion (`ProxyJump`) & Least-Privilege IAM

- **SSH ProxyJump:** Configured `~/.ssh/config` with `ProxyJump s09-a` to reach `EC2-B` directly from the local terminal while keeping `S09-key.pem` strictly on the local workstation. Verified private connectivity via `hostname -I` on `EC2-B`.
- **IAM Inline Policy ([`policies/s09-read-report-policy.json`](./policies/s09-read-report-policy.json)):** Attached role `S09-EC2-S3` to `EC2-B` granting **only** `s3:GetObject` on `rapport.txt` (no `s3:ListBucket`, no static IAM access keys).

---

## 🔍 Verification & Troubleshooting Results

- **Before Gateway Endpoint:** Running `aws s3api get-object` from `EC2-B` resulted in a **`Connect timeout`** — proving that an IAM role alone grants permissions but does not provide a network path to S3 without a VPC Endpoint or outbound Internet path (NAT Gateway + IGW).
- **After Creating `S09-S3-Gateway`:** Associated `com.amazonaws.us-east-2.s3` (Type: `Gateway`) with `S09-RT-B`. Re-running `aws s3api get-object` succeeded immediately (`SSE-S3` / `AES256` encrypted) and `cat /tmp/rapport.txt` returned `S09 private access OK`.
- **Least-Privilege Check:** Running `aws s3api list-objects-v2` returned **`AccessDenied`** for `s3:ListBucket`, confirming strict separation between network reachability and IAM permissions.

---

## 🧭 Advanced Connectivity Concepts (Simulated)

Studied without deploying paid resources:
- **VPC Peering:** Non-transitive private link between two VPCs (`A-B` + `B-C` does not allow `A → C`).
- **AWS Transit Gateway:** Central hub for multi-VPC topologies (one attachment per VPC).
- **Interface Endpoint (AWS PrivateLink):** Private ENI-based access to supported services (e.g., Secrets Manager) over TCP 443.
- **Site-to-Site VPN & Direct Connect:** Encrypted IPsec tunnels over the Internet vs. dedicated private links from on-premises datacenters (Direct Connect does not encrypt traffic by default; add MACsec or IPsec if required).

---

## 📁 Scripts & Config Templates

- [`scripts/ssh-config.example`](./scripts/ssh-config.example) — OpenSSH `ProxyJump` template for connecting to `EC2-B` via `EC2-A` without copying the private key (test with `ssh s09-a`, `hostname -I`, `exit`, `ssh s09-b`, `hostname -I`, and `aws --version`).
- [`scripts/test-s3-endpoint.sh`](./scripts/test-s3-endpoint.sh) — AWS CLI validation script to run on `EC2-B` (`chmod +x scripts/test-s3-endpoint.sh && ./scripts/test-s3-endpoint.sh <YOUR_BUCKET_NAME> us-east-2`).
- [`policies/s09-read-report-policy.json`](./policies/s09-read-report-policy.json) — Least-privilege IAM inline policy allowing only `s3:GetObject` on `rapport.txt`.

---

## 🧹 Resource Cleanup & Cost Control

- Terminated `EC2-A` and `EC2-B` instances and verified no unattached EBS volumes remained.
- Deleted `S09-S3-Gateway` endpoint and `S09-Peer` peering connection (removing associated prefix list and peering routes).
- Emptied and deleted the private S3 bucket, and removed IAM role `S09-EC2-S3` and its inline policy.
- Disassociated and deleted custom route tables, subnets, security groups (`S09-SG-A`, `S09-SG-B`), detached and deleted `S09-IGW-A`, deleted VPCs `S09-A` and `S09-B`, and removed the dedicated `S09-key` key pair (plus local `.pem` file and SSH config entries if no longer needed).
- Checked **AWS Billing & Budgets** and kept budget alerts active (billing data can be delayed, so follow up the next day to confirm no unexpected charges).
