# Legacy baseline

Golden baseline that the dbt migration's parity is measured against.

| | |
|---|---|
| Table | `de-portfolio-marri.commerce_core_audit.legacy_revenue_report_baseline` |
| Source | `commerce_core_legacy.legacy_revenue_report` (`legacy/legacy_revenue_report.sql`) |
| Captured | 2026-12-07 |
| Raw data | `thelook_raw`, copied 2026-12-07 via `scripts/refresh_raw.sh` |
| Grain | month × category × country |
| Rows | 14,410 |
| gross_revenue | 9,482,467.53 |
| booked_revenue | 8,066,507.34 |
| net_revenue | 2,357,361.48 |
| units_sold | 300,660 |
| Fingerprint | `1040901176217894321` (`bit_xor(farm_fingerprint(to_json_string(row)))`, excluding `baseline_captured_at`) |

The table is write-once (`create table`, not `create or replace`).

**Do not run `scripts/refresh_raw.sh` until Phase D is complete.** If the raw layer has to change,
capture a new baseline deliberately and record it here with the reason.
