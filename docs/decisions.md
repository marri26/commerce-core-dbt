# Decisions (ADRs)

Each record: context (the observation and its evidence), decision, consequences, alternatives.
Records are append-only: a changed decision gets a new ADR that supersedes the old one.

---

## ADR-001 · Run in asia-south1 with a copied raw layer
**Status:** Accepted · 2026-12-07 · Phase A

**Context.** Data must live in Mumbai (asia-south1). The source, `bigquery-public-data.thelook_ecommerce`, is in US, and BigQuery cannot query across locations. Measured sizes: the 6 tables used = ~126 MB; the unused `events` table = 384 MB. A daily full-dataset DTS copy was estimated at ~₹190/month.

**Decision.** Copy only the 6 tables with a cross-region `bq cp` into `thelook_raw` (asia-south1), run manually via `scripts/refresh_raw.sh`. All datasets and the dbt profile use asia-south1.

**Consequences.** ~₹2 per refresh. Raw data is frozen between refreshes — useful for parity, and source freshness warns after 7 days. The refresh is not atomic (tables copied sequentially). No scheduling until the DE track.

**Alternatives.** Stay in US (free, no residency). Daily DTS dataset copy (also copies `events`; ~₹190/month).

---

## ADR-002 · Money as NUMERIC; round prices, not costs
**Status:** Accepted · 2026-12-09 · B1.5–B1.6

**Context.** thelook stores money as FLOAT64 artefacts (`0.0199999995529651` for 0.02). Profiling: 0 of 181,018 sale prices and 0 of 29,120 retail prices have real sub-cent precision; 24,417 of 29,120 product costs (84%) do. Float vs exact sums of sale price differ by 0.01 over 181k rows.

**Decision.** Cast all money to NUMERIC in staging. Prices and charged amounts are rounded to 2 dp; derived amounts (cost) are cast without rounding.

**Consequences.** Exact, deterministic sums downstream. Sub-cent residuals against the float-based legacy view are expected in parity (D5).

**Alternatives.** Keep FLOAT64 (non-deterministic sums). Round everything to cents (distorts margin on 84% of products).

---

## ADR-003 · Keep personal data out of staging and snapshot history
**Status:** Accepted · 2026-12-09 · B1.7, B6

**Context.** Raw `users` holds names, email, street address, postal code and coordinates. Snapshots keep every version indefinitely.

**Decision.** `stg_thelook__users` selects only id, age, gender, traffic source, city, state, country and sign-up time. SCD2 snapshots read staging, not raw. Warehouse coordinates are kept (business data, not personal).

**Consequences.** No PII in marts, docs or snapshot history. Reversible: raw remains in `thelook_raw`.

**Alternatives.** Snapshot raw (permanent PII history). Mask PII downstream (it still exists in intermediate layers).

---

## ADR-004 · Metadata-based source freshness
**Status:** Accepted · 2026-12-11 · B2

**Context.** Raw tables have no load timestamp; our load rewrites whole tables. Event timestamps can be future-dated (`delivered_at` observed up to 2 days ahead).

**Decision.** No `loaded_at_field`: freshness uses table last-modified metadata. Warn after 7 days, error after 30 (manual refresh cadence). Batch freshness flag enabled.

**Consequences.** Freshness measures the load, not data recency; a recency test follows in C3.

**Alternatives.** `loaded_at_field: created_at` (measures events, and future dates would always pass).

---

## ADR-005 · Derive a payments fact from order items
**Status:** Accepted · 2026-12-11 · B4.1

**Context.** The brief requires `fct_order_payments`; thelook has no payments table.

**Decision.** One charge per order, at order time, for the full basket. One refund per cancelled or returned item, at `returned_at` (cancellations: at order time, as thelook records no cancellation time). Refunds are negative amounts.

**Consequences.** Reconciles exactly: net cash 8,110,180.79 = revenue excluding cancelled and returned items; charge = basket for every order. Cancellation refund timing is an assumption.

**Alternatives.** No payments fact (brief requires one). Random synthetic payments (not traceable to source).

---

## ADR-006 · Date revenue by order time, not item time
**Status:** Accepted · 2026-12-14 · B7.2

**Context.** `agg_daily_revenue` summed 166,398 daily orders against 125,277 actual orders. Comparing `order_items.created_at` with `orders.created_at`: identical for 4 of 181,018 items; 102,789 items earlier (up to 237 min) and 78,225 later (up to 5,783 min); 81,264 items (45%) fall on a different date; 32,009 orders span several item dates. Staging had renamed the item timestamp `ordered_at` without checking its meaning.

**Decision.** `ordered_at` / `ordered_date` come from `orders.created_at`. The item timestamp is kept as `item_created_at`. Payment charges are dated at order time.

**Consequences.** Rebuild `stg_thelook__order_items+` with `--full-refresh`. Daily order counts sum to 125,277; revenue totals unchanged. The legacy view dates by item time in Los Angeles time, so monthly differences against legacy are expected and explained in D5.

**Alternatives.** Keep item time (double-counts orders, misdates 45% of items). Earliest item time per order (no business meaning).

---

## ADR-007 · Anchor the incremental lookback on now
**Status:** Accepted · 2026-12-14 · B7.1

**Context.** In `fct_order_items`, `max(last_event_at)` was 2026-12-16 when the current time was 2026-12-14: thelook writes future `shipped_at` / `delivered_at`. A window anchored on the max could start in the future and skip real updates.

**Decision.** Window start = `least(max(last_event_at), current_timestamp()) - 3 days`.

**Consequences.** The merge reprocessed 449 rows instead of 158 — the correct set. Robust to any future-dated source values.

**Alternatives.** Anchor on max (fragile). Cap source timestamps at now (alters source data).

---

## ## ADR-008 · Incremental strategies: merge for facts, insert_overwrite for aggregates
**Status:** Accepted · 2026-12-15 · B7

**Context.** Rebuilding `fct_order_items` (181k rows) and `agg_daily_revenue` in full on every run does not scale to a production-size fact. Order items change after creation (shipped → delivered → returned); a daily aggregate must be recomputed per day as a whole when any item of that day changes.

**Decision.**
- `fct_order_items`: `incremental_strategy='merge'` on `unique_key='order_item_id'`. Source rows selected by `last_event_at` within a 3-day lookback (anchored per ADR-007), `on_schema_change='fail'`.
- `agg_daily_revenue`: `incremental_strategy='insert_overwrite'` on daily partitions of `ordered_date`, recomputing every day in the last 30 days in full. No unique key needed: the partition is the unit replaced.
- Weekly `--full-refresh` of `agg_daily_revenue` catches changes older than 30 days (the aggregate is ~2.8k rows, so a full rebuild is cheap).

**Consequences.** Merge re-applies unchanged rows in the window (idempotent). Measured before partitioning (ADR-009), an incremental merge run cost **49.9 MiB vs 24.1 MiB for a full rebuild**: the merge scanned the whole target. Merge without a partition strategy is an anti-pattern — fixed in ADR-009.

**Alternatives.** `append` (duplicates re-processed rows). Merge for the aggregate (a day's totals can't be patched by changed rows; must be recomputed). `delete+insert` (equivalent here; insert_overwrite is BigQuery's native partition swap).

---

## ADR-009 · Partition, cluster and guard fct_order_items
**Status:** Accepted · 2026-12-15 · B8

**Context.** Measured: ~64 rows per day, ~1,886 per month, 96 months; max order-to-last-event lifecycle **10 days** (p99 8). Before: 27.0 MB, unpartitioned; each incremental run 49.9 MiB (source job 25.5 + MERGE 24.4), per `INFORMATION_SCHEMA.JOBS` (dbt's log reports only the MERGE).

**Decision.**
- `partition_by` `ordered_date`, **monthly** (daily partitions would hold ~64 rows).
- `cluster_by` `product_id`, `user_id` — highest-cardinality filter and join columns.
- `require_partition_filter=true` — unfiltered queries error instead of scanning all partitions.
- `incremental_predicates`: MERGE target restricted to the last 30 days; the source filter uses the **same** window so no source row can miss its target match (which would insert a duplicate). 30 days = 10-day max lifecycle + buffer.

**Consequences (measured).**
- MERGE: **24.4 → 1.3 MiB (−95%)**. Per incremental run: **49.9 → 27.6 MiB (−45%)**.
- Reading one column for the last 2 months: **4.34 MB → 0.39 MB (−91%)**; unfiltered query → error.
- Everything reading the fact needs an `ordered_date` filter: tests use `where: ordered_date >= '1900-01-01'`; `agg_daily_revenue`'s full-refresh path states the same.
- Remaining cost is the unpartitioned raw read (~26 MiB per run). Next lever, out of scope here: a partitioned raw layer or incremental staging (DE track).
- At 27 MB, absolute savings are small (BigQuery bills ≥10 MB per table referenced); the configuration is chosen for the pattern at production scale.

**Alternatives.** Daily partitions (tiny partitions, partition-count pressure). No `incremental_predicates` (MERGE scans the whole target). Predicates without a matching source window (silent duplicate risk).
