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

## ADR-008 · Incremental strategies: merge for facts, insert_overwrite for aggregates
**Status:** Proposed · completed in B7.3
