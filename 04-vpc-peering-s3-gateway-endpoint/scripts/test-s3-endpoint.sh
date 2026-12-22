#!/bin/bash
# ==============================================================================
# AWS Lab 04 (S09) - S3 Gateway Endpoint & IAM Least-Privilege Test Script
#
# Purpose:
#   Run this script from EC2-B (private subnet, no Internet route) to validate:
#     1. Network reachability to Amazon S3 via the Gateway VPC Endpoint
#     2. Least-privilege IAM permissions (s3:GetObject allowed, s3:ListBucket denied)
#
# Prerequisites:
#   - AWS CLI v2 installed on EC2-B (included by default on Amazon Linux 2023)
#   - IAM role S09-EC2-S3 attached to EC2-B (allowing only s3:GetObject on rapport.txt)
#   - Bucket and S3 Gateway Endpoint located in the same AWS region
#
# Usage:
#   chmod +x test-s3-endpoint.sh
#   ./test-s3-endpoint.sh <YOUR_BUCKET_NAME> [REGION]
#
# Example:
#   ./test-s3-endpoint.sh my-s09-bucket us-east-2
# ==============================================================================

# --- 1. Script arguments and configuration ---

# $1: Required S3 bucket name.
# ${1:?msg} stops the script and prints the usage message if $1 is missing or empty.
BUCKET="${1:?Usage: $0 <YOUR_BUCKET_NAME> [REGION]}"

# $2: Optional AWS region.
# ${2:-default} falls back to "us-east-2" if no second argument is provided.
REGION="${2:-us-east-2}"

# Name (object key) of the file stored in the S3 bucket.
KEY="rapport.txt"

# Local path on EC2-B where the downloaded object will be saved.
OUT="/tmp/rapport.txt"

# Limit AWS CLI to 1 total attempt (initial request only, 0 automatic retries).
# Without this, a missing VPC Endpoint causes long retry delays before failing.
# 'export' exposes this variable to child processes such as the 'aws' command.
export AWS_MAX_ATTEMPTS=1

# --- 2. Test 1: Download a single object (s3:GetObject) ---
# Expected result:
#   - BEFORE creating the S3 Gateway Endpoint -> Connect timeout (no network path)
#   - AFTER creating the S3 Gateway Endpoint  -> JSON metadata + file content printed
echo "=== 1. Testing s3:GetObject (timeout before endpoint, success after) ==="

# 'if' checks the exit code of 'aws s3api get-object' (0 = success, non-zero = error).
# Flags used below:
#   --bucket               Target S3 bucket name
#   --key                  Object key (file name/path) inside the bucket
#   --region               AWS region where the bucket resides
#   --cli-connect-timeout  Max seconds (5) to establish the network connection
#   --cli-read-timeout     Max seconds (5) to wait for a response after connecting
#   "$OUT"                 Local output file path where object contents are written
#                          (object metadata JSON is printed to stdout)
if aws s3api get-object \
  --bucket "$BUCKET" \
  --key "$KEY" \
  --region "$REGION" \
  --cli-connect-timeout 5 \
  --cli-read-timeout 5 \
  "$OUT"; then
  echo "--- Object content ---"
  # Display the downloaded file's contents.
  cat "$OUT"
  # Print a trailing newline so the shell prompt stays on a separate line.
  echo ""
else
  # Executed only if the command returns a non-zero exit code (timeout or error).
  # Note: An AccessDenied error instead of a timeout means the network path works
  #       and the IAM role/policy should be checked.
  echo "GetObject failed (expected Connect timeout if S3 Gateway Endpoint is not attached)."
fi

# --- 3. Test 2: List bucket contents (s3:ListBucket) ---
# Expected result:
#   - AccessDenied when the Gateway Endpoint is active, confirming the IAM role
#     follows least privilege (it allows s3:GetObject, not s3:ListBucket).
echo "=== 2. Testing s3:ListBucket (expected: AccessDenied) ==="

# 'aws s3api list-objects-v2' requests a listing of objects in the bucket.
# It uses the same region and 5-second timeouts as Test 1.
# The '||' operator runs the echo fallback only if the AWS command fails (non-zero exit code).
aws s3api list-objects-v2 \
  --bucket "$BUCKET" \
  --region "$REGION" \
  --cli-connect-timeout 5 \
  --cli-read-timeout 5 \
  || echo "ListObjectsV2 denied as expected (s3:ListBucket not allowed by role)."
