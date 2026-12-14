# Data model

## Grain register

Every model declares its grain: "one row per ___". Facts get a uniqueness test on the grain key (B5/C2).

| Model | Layer | Grain: one row per | Key |
|---|---|---|---|
| `stg_thelook__orders` | staging | order | `order_id` |
| `stg_thelook__order_items` | staging | order item | `order_item_id` |
| `stg_thelook__products` | staging | product | `product_id` |
| `stg_thelook__users` | staging | user | `user_id` |
| `stg_thelook__inventory_items` | staging | physical inventory unit | `inventory_item_id` |
| `stg_thelook__distribution_centers` | staging | warehouse | `distribution_center_id` |
| `int_payments__derived_from_order_items` | intermediate | payment (charge or refund) | `payment_id` |
| `int_orders__revenue_and_payments` | intermediate | order | `order_id` |
| `dim_date` | mart | calendar day | `date_day` |
| `fct_order_items` | mart | order item | `order_item_id` (unique + not_null) |
| `fct_order_payments` | mart | payment | `payment_id`; combination `order_id + payment_type + order_item_id` |
| `snap_products` | snapshot | product version (as captured) | `product_id` + `dbt_valid_from` |
| `snap_customers` | snapshot | customer version (as captured) | `user_id` + `dbt_valid_from` |
| `dim_product` | mart | product version (SCD2, first version back-dated) | `product_version_key` |
| `dim_customer` | mart | customer version (SCD2 location, Type 1 rest) | `customer_version_key` |
| `dim_geography` | mart | country + state + city | `geography_key` |
## Derived payments (assumption)

thelook has no payments table. `int_payments__derived_from_order_items` derives one deterministically:
- **Charge**: one per order, at checkout, for the full basket (sum of item sale prices).
- **Refund**: one per cancelled or returned item, for that item's price, as a negative amount.
  Returned items are refunded at `returned_at`; thelook records no cancellation time, so cancelled items are refunded at order time.

Reconciliation (thelook_raw copied 2026-12-07): 125,277 charges = 10,800,066.70; 45,255 refunds = −2,689,885.91;
net 8,110,180.79 = revenue of items not cancelled or returned. Charge equals basket for every order.

## Fan-out: order items × payments

**What happened.** `analyses/fan_out_revenue_wrong.sql` joins `stg_thelook__order_items` (grain: item) to the payments model (grain: payment) on `order_id`. An order with *n* items and *m* payments produces *n × m* rows.

| | Correct | After naive join | Error |
|---|---|---|---|
| Rows | 181,018 items | 266,391 | 1.47× |
| Item revenue | **10,800,066.70** | 15,875,108.72 | **+47.0%** |
| Net cash | **8,110,180.79** | 15,350,690.73 | **+89.3%** |

`count(distinct order_item_id)` after the join was still 181,018. A distinct-count check passes while revenue is overstated by 47%.

**Fix.** `int_orders__revenue_and_payments` aggregates items and payments to order grain separately, then joins 1:1 on `order_id`. Result: 125,277 rows, one per order; totals match the correct column exactly.

**Detection.** Compare row counts before and after the join; compare `count(*)` with `count(distinct <grain key>)`; reconcile sums against the source total.

**Prevention.** Rule: aggregate to a common grain *before* joining. Enforced by a uniqueness test on each model's grain key (B5, C2).
