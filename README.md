# commerce-core-dbt

Revenue modelling on the thelook ecommerce dataset with dbt + BigQuery. Work in progress.

## Setup

Needs [uv](https://docs.astral.sh/uv/), the gcloud CLI, and a GCP project with billing enabled
(the BigQuery sandbox doesn't support DML, which snapshots and incremental models need).
Source data is `bigquery-public-data.thelook_ecommerce`, so datasets are created in the `US` location.

```bash
git clone https://github.com/marri26/commerce-core-dbt.git
cd commerce-core-dbt
uv sync
uv run pre-commit install

gcloud auth application-default login
export DBT_GCP_PROJECT=<your-gcp-project>   # defaults to the author's project
export DBT_USER=<your-name>                 # dev dataset: commerce_core_dev_<your-name>

uv run dbt debug
```
