#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# bootstrap-state-bucket.sh
#
# Run ONCE per AWS account. Creates the S3 bucket that stores Terraform state
# for every client/project/environment in this account.
#
# Why not create it with Terraform? Terraform needs somewhere to store its state
# BEFORE it can create anything - so this one bucket is made with the AWS CLI.
#
# Usage:
#   ./scripts/bootstrap-state-bucket.sh            # uses eu-west-2
#   ./scripts/bootstrap-state-bucket.sh us-east-1  # or pick a region
# -----------------------------------------------------------------------------
set -euo pipefail

REGION="${1:-eu-west-2}"

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="tfstate-${ACCOUNT_ID}-${REGION}"

echo "AWS account : ${ACCOUNT_ID}"
echo "Region      : ${REGION}"
echo "Bucket      : ${BUCKET}"
echo

if aws s3api head-bucket --bucket "${BUCKET}" 2>/dev/null; then
  echo "Bucket already exists - nothing to create."
else
  echo "Creating bucket..."
  if [ "${REGION}" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "${BUCKET}" --region "${REGION}"
  else
    aws s3api create-bucket --bucket "${BUCKET}" --region "${REGION}" \
      --create-bucket-configuration LocationConstraint="${REGION}"
  fi
fi

echo "Turning on versioning (keeps old copies of state so mistakes can be undone)..."
aws s3api put-bucket-versioning --bucket "${BUCKET}" \
  --versioning-configuration Status=Enabled

echo "Turning on default encryption..."
aws s3api put-bucket-encryption --bucket "${BUCKET}" \
  --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"},"BucketKeyEnabled":true}]}'

echo "Blocking all public access..."
aws s3api put-public-access-block --bucket "${BUCKET}" \
  --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

echo
echo "Done. Put this line in every environments/<client>/<env>.backend.hcl file:"
echo
echo "  bucket = \"${BUCKET}\""