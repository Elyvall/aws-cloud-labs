# 🪣 AWS Lab 02: Amazon S3 Security, Versioning & Lifecycle Management

Hands-on lab configuring a private **Amazon S3** bucket with security best practices, testing anonymous access blocking, managing object versions and delete markers, exploring S3 Lifecycle rules, and performing full cleanup.

---

## ⚙️ Bucket Configuration

| Parameter | Value |
| :--- | :--- |
| **Bucket Type** | General purpose |
| **Region** | `ca-central-1` (Canada Central) |
| **Bucket Name** | `aws-clf02-lab-s6-2026-xxxx` (globally unique) |
| **Object Ownership** | ACLs disabled (*Bucket owner enforced*) |
| **Block Public Access** | **Block all public access** (all 4 settings enabled) |
| **Default Encryption** | SSE-S3 (Amazon S3 managed keys) |
| **Object Lock** | Disabled |
| **Storage Class** | S3 Standard |

---

## 🔒 Security & Permissions Verification

* Uploaded a sample test object (`rapport.txt`) to the bucket and verified its key, size, storage class, and SSE-S3 encryption.
* Tested the unsigned **Object URL** in an incognito browser window → Confirmed **HTTP 403 (`AccessDenied`)**, validating that **Block Public Access** prevents unauthenticated access while authorized IAM identities can still access the object in the console.

---

## 🔄 Versioning & Object Recovery Workflow

**State progression tested:**
`V1 (Version ID: null)` ➔ `V2` ➔ `V3` ➔ `Simple Delete (Delete Marker added)` ➔ `Remove Delete Marker` ➔ `V3 Restored`

* Enabled **Bucket Versioning** and uploaded successive updates (`Version 2` and `Version 3`) of `rapport.txt`.
* Enabled **Show versions** to inspect all three versions and downloaded an older version without overwriting the current one.
* Performed a simple delete (without specifying a Version ID), confirmed the object was hidden by a **Delete Marker**, then permanently deleted only the Delete Marker to restore `Version 3`.

---

## ⏳ S3 Lifecycle Exploration (Simulated)

Explored **Management → Lifecycle rules** without applying live transitions (to avoid minimum storage duration and archival retrieval costs):
* **Simulated Rule (`archivage-rapports`, prefix `rapports/`):**
  * Transition current versions to **S3 Standard-IA** after **30 days**
  * Transition to **S3 Glacier Flexible Retrieval** after **90 days**
  * Expire objects after **365 days**
* **Key Takeaway:** Objects smaller than **128 KB** are not transitioned by default in new Lifecycle rules unless explicitly filtered.

---

## 🧹 Resource Cleanup & Cost Control
* Used **Empty** on the lab bucket to permanently remove all objects, noncurrent versions, and delete markers.
* Verified the bucket was completely empty (with **Show versions** enabled), then deleted the bucket.
* Checked **AWS Billing & Budgets** while keeping MFA and budget alerts active.
