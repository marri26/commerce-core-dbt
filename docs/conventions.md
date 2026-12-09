# Conventions

## Layers and model names
| Layer | Folder | Name | Materialization | Rules |
|---|---|---|---|---|
| Sources | `models/staging/thelook/` | `_thelook__sources.yml` | — | One source, `thelook`, pointing at the `thelook_raw` dataset |
| Staging | `models/staging/thelook/` | `stg_thelook__<entity>` | view | One model per source table. Rename, cast, standardise. No joins, no aggregation, no business logic. |
| Intermediate | `models/intermediate/` | `int_<entity>__<what_it_does>` | view | Joins, business logic, grain shifts. Not exposed to consumers. |
| Marts | `models/marts/` | `fct_<event>`, `dim_<entity>`, `agg_<grain>_<subject>` | table / incremental | Public, contracted, tested at the grain. |

YAML per folder: `_<source>__sources.yml`, `_<folder>__models.yml`.

## Columns
- Primary key: `<entity>_id` (`order_item_id`, never `id`). Foreign keys use the same name as the key they reference.
- Timestamps: `<event>_at`, TIMESTAMP, UTC. Dates: `<event>_date`.
- Booleans: `is_` / `has_` prefix.
- Money: `<name>_amount`, cast to `NUMERIC`. Never FLOAT64. Prices and charged amounts are rounded to 2 dp (verified whole cents); derived amounts such as cost are cast without rounding.
- Categorical values (status etc.): lowercase.
- No abbreviations in column names, CTE names or table aliases (aliases ≥ 3 chars, enforced by sqlfluff AL06).

## Model structure
1. Import CTEs: `select * from {{ source() }}` / `{{ ref() }}`, one per input.
2. Logic CTEs, named for what they hold.
3. Final `select` from the last CTE.

## Time
All timestamps are UTC. Reporting dates (`*_date`, months) are derived in UTC.
The legacy report used `America/Los_Angeles`; this difference is a documented business-rule change (see `docs/business-rules.md`).
