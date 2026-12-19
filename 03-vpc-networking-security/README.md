# 🌐 AWS Lab 03: Custom VPC, Routing & Multi-Layer Security (SG & NACL)

Hands-on lab building a custom **Amazon VPC** with public and private subnets, configuring route tables and an Internet Gateway, verifying internal and external EC2 connectivity, testing **Security Groups** (stateful) vs. **Network ACLs** (stateless), and performing full resource cleanup.

---

## 🏗️ Network Architecture

**Traffic Flow:**
* **External:** `User Browser / CLI` ➔ `Internet` ➔ `S8-IGW` ➔ `S8-Public (10.8.1.0/24)` ➔ `S8-SG-Web` ➔ `S8-Web (Public + Private IPv4)`
* **Internal:** `S8-Web` ➔ `VPC Local Route (10.8.0.0/16)` ➔ `S8-Private (10.8.2.0/24)` ➔ `S8-SG-Backend` ➔ `S8-Backend (Private IPv4 only)`

| Component | Name | Configuration |
| :--- | :--- | :--- |
| **VPC** | `VPC-S8` | IPv4 CIDR `10.8.0.0/16`, No IPv6, Default tenancy (single AZ) |
| **Public Subnet** | `S8-Public` | `10.8.1.0/24` — associated with `S8-RT-Public` |
| **Private Subnet** | `S8-Private` | `10.8.2.0/24` — associated with `S8-RT-Private` |
| **Internet Gateway** | `S8-IGW` | Attached to `VPC-S8` |
| **Public Route Table** | `S8-RT-Public` | `10.8.0.0/16` → `local` / `0.0.0.0/0` → `S8-IGW` |
| **Private Route Table** | `S8-RT-Private` | `10.8.0.0/16` → `local` only |

---

## ⚙️ Compute & Security Groups

| Resource | Configuration |
| :--- | :--- |
| **S8-SG-Web** | Inbound: `TCP 22 (SSH)` & `TCP 80 (HTTP)` from `My IP (/32)` — Outbound: All traffic `0.0.0.0/0` |
| **S8-SG-Backend** | Inbound: `TCP 80 (HTTP)` from **Source: `S8-SG-Web`** (SG referencing) — Outbound: All traffic `0.0.0.0/0` |
| **S8-Web (EC2)** | Amazon Linux 2023 (`t3.micro`), `S8-Public`, Public IPv4 enabled, provisioned via `scripts/user-data-http.sh` |
| **S8-Backend (EC2)** | Amazon Linux 2023 (`t3.micro`), `S8-Private`, Public IPv4 disabled, provisioned via `scripts/user-data-http.sh` |

---

## 🔍 Connectivity & Security Tests

* **End-to-End Connectivity:** Verified `curl http://<IP_WEB>/` returned `AWS Lab S8 - WEB`, connected via SSH (`S8-Key.pem`), and ran `curl http://<IP_BACKEND>/` from `S8-Web` to confirm `AWS Lab S8 - BACKEND` over the VPC local route.
* **Security Group Test (Stateful):** Removed inbound `TCP 80` on `S8-SG-Web` → HTTP requests timed out; re-added `TCP 80` → connectivity restored immediately.
* **Custom NACL Test (Stateless & Rule Precedence):**
  * Created `S8-NACL-Test` (default `* DENY` inbound/outbound) and associated it with `S8-Public` → confirmed all HTTP/SSH traffic was blocked.
  * Added inbound rules `100` (HTTP), `110` (SSH), `120` (ephemeral ports `1024-65535` from `10.8.2.0/24`), and outbound rule `100` (`All traffic`) → connectivity restored.
  * Added inbound rule `90` (`DENY TCP 80` from `My IP/32`) → confirmed rule `90` overrode rule `100` (lowest rule number wins). Removed rule `90` and re-associated `S8-Public` with the Default NACL.

---

## 🧭 NAT Gateway & Elastic IP (Simulated)

To allow outbound Internet access from `S8-Private` without exposing `S8-Backend`:
`S8-Backend (Private IPv4)` ➔ `Public NAT Gateway + Elastic IP (in S8-Public)` ➔ `S8-IGW` ➔ `Internet`
*(Simulated only — not deployed in this lab to avoid hourly NAT Gateway and Elastic IP charges.)*

---

## 🧹 Resource Cleanup & Cost Control
* Terminated `S8-Web` and `S8-Backend` EC2 instances and verified no unattached EBS volumes remained.
* Deleted `VPC-S8` (automatically removing associated subnets, route tables, IGW, custom Security Groups, and `S8-NACL-Test`).
* Deleted the dedicated `S8-Key` key pair and verified **AWS Billing & Budgets** for zero residual charges.
