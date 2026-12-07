#!/usr/bin/env bash
# Copy the six thelook tables this project uses from the public US dataset
# into thelook_raw (asia-south1). Cross-region copy: ~126 MB per run.
set -euo pipefail
export PYTHONWARNINGS="ignore"   # silence gcloud-bundled urllib3 warnings

PROJECT="${DBT_GCP_PROJECT:-de-portfolio-marri}"
SRC="bigquery-public-data:thelook_ecommerce"
DST="${PROJECT}:thelook_raw"
TABLES=(orders order_items products users inventory_items distribution_centers)

for t in "${TABLES[@]}"; do
  echo "copying ${t}..."
  bq --project_id="${PROJECT}" cp -f -q "${SRC}.${t}" "${DST}.${t}"
done
echo "done: ${#TABLES[@]} tables -> ${DST}"
