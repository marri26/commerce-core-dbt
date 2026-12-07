# commerce-core-dbt

Revenue modelling on the thelook ecommerce dataset with dbt + BigQuery. Work in progress.

## Setup

Needs [uv](https://docs.astral.sh/uv/), the gcloud CLI, and a GCP project with billing enabled
(the BigQuery sandbox doesn't support DML, which snapshots and incremental models need).
Everything runs in `asia-south1` (Mumbai). The six thelook tables used are copied from
`bigquery-public-data.thelook_ecommerce` (US) into a `thelook_raw` dataset by `scripts/refresh_raw.sh`
(~126 MB cross-region copy per run).

```bash
git clone https://github.com/marri26/commerce-core-dbt.git
cd commerce-core-dbt
uv sync
uv run pre-commit install

gcloud auth application-default login
export DBT_GCP_PROJECT=<your-gcp-project>   # defaults to the author's project
export DBT_USER=<your-name>                 # dev dataset: commerce_core_dev_<your-name>

bq --location=asia-south1 mk --dataset $DBT_GCP_PROJECT:thelook_raw
bq --location=asia-south1 mk --dataset $DBT_GCP_PROJECT:commerce_core_legacy
./scripts/refresh_raw.sh

uv run dbt debug
```
