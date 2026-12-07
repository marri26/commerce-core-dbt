/*
  legacy_revenue_report
  ---------------------
  Monthly revenue + margin by category and country.
  Used by: Exec Revenue, Category Margin, Country Sales, Marketing Weekly dashboards.
  Original author left in 2023. DO NOT CHANGE without checking with finance!!
  2023-03: "fixed margin calc" (added product margin)
  2023-09: added net margin for finance (3% payment fee per finance email)
*/
select
    rpt_month,
    category,
    country,
    region,
    category_group,
    orders_cnt,
    items_cnt,
    units_sold,
    round(gross_rev, 2) as gross_revenue,
    round(booked_rev, 2) as booked_revenue,
    round(net_rev, 2) as net_revenue,
    round(returned_rev, 2) as returned_revenue,
    round(total_cost, 2) as total_cost,
    round(safe_divide(gross_rev - total_cost, gross_rev) * 100, 2) as margin_pct,
    round(avg_prod_margin * 100, 2) as product_margin_pct,
    case when net_rev = 0 then 0  -- fix div by zero (2023-10)
         else round((net_rev - net_cost - net_rev * 0.03) / net_rev * 100, 2)
    end as net_margin_pct,
    round(gross_margin_amt, 2) as margin_amt,
    round(gross_rev / orders_cnt, 2) as aov,
    round(cancelled_items / items_cnt * 100, 1) as cancel_rate_pct,
    round(returned_items / items_cnt * 100, 1) as return_rate_pct,
    is_current_month
from (
select
    rpt_month,
    category,
    country,
    region,
    category_group,
    count(distinct order_id) as orders_cnt,
    count(item_id) as items_cnt,
    sum(order_num_items) as units_sold,
    sum(sale_price) as gross_rev,
    sum(case when is_cancelled = 0 then sale_price else 0 end) as booked_rev,
    sum(case when is_settled = 1 then sale_price else 0 end) as net_rev,
    sum(case when is_returned = 1 then sale_price else 0 end) as returned_rev,
    sum(item_cost) as total_cost,
    sum(case when is_settled = 1 then list_cost else 0 end) as net_cost,
    sum(item_margin) as gross_margin_amt,
    avg(prod_margin) as avg_prod_margin,
    sum(is_cancelled) as cancelled_items,
    sum(is_returned) as returned_items,
    max(is_current_month) as is_current_month
from (
  select
      b.*,
      case when b.item_status = 'Cancelled' then 1 else 0 end as is_cancelled,
      case when b.item_status = 'Returned' then 1 else 0 end as is_returned,
      case when b.item_status in ('Complete') then 1 else 0 end as is_settled,
      b.sale_price - b.item_cost as item_margin,
      (b.retail_price - b.list_cost) / b.retail_price as prod_margin,
      case
          when b.country in ('United States') then 'North America'
          when b.country in ('Brasil', 'Colombia') then 'LATAM'
          when b.country in ('United Kingdom', 'France', 'Germany', 'Spain', 'Belgium', 'Poland', 'Austria') then 'Europe'
          when b.country in ('China', 'Japan', 'South Korea') then 'APAC'
          when b.country = 'Australia' then 'APAC'
          else 'Other'
      end as region,
      case
          when b.category in ('Jeans', 'Pants', 'Shorts', 'Pants & Capris', 'Leggings', 'Skirts') then 'Bottoms'
          when b.category in ('Tops & Tees', 'Sweaters', 'Fashion Hoodies & Sweatshirts', 'Blazers & Jackets',
                              'Outerwear & Coats', 'Suits & Sport Coats', 'Suits', 'Dresses', 'Jumpsuits & Rompers') then 'Apparel'
          when b.category in ('Intimates', 'Sleep & Lounge', 'Socks', 'Socks & Hosiery', 'Underwear', 'Swim',
                              'Plus', 'Maternity', 'Clothing Sets') then 'Basics'
          else 'Accessories & Other'
      end as category_group,
      case when b.rpt_month = date_trunc(current_date(), month) then 1 else 0 end as is_current_month
  from (
      select
          oi.id as item_id,
          oi.order_id,
          oi.user_id,
          o.user_id as order_user_id,
          oi.status as item_status,
          o.status as order_status,
          date_trunc(date(oi.created_at, 'America/Los_Angeles'), month) as rpt_month,
          oi.created_at,
          oi.sale_price,
          ii.cost as item_cost,
          p.cost as list_cost,
          p.retail_price,
          p.category,
          p.brand,
          u.country,
          o.num_of_item as order_num_items
      from `de-portfolio-marri.thelook_raw.order_items` oi
      join `de-portfolio-marri.thelook_raw.orders` o on oi.order_id = o.order_id
      join `de-portfolio-marri.thelook_raw.users` u on oi.user_id = u.id
      join `de-portfolio-marri.thelook_raw.products` p on oi.product_id = p.id
      left join `de-portfolio-marri.thelook_raw.inventory_items` ii on oi.inventory_item_id = ii.id
      where oi.created_at >= '2022-01-01'
        and oi.created_at < '2026-12-01'
        -- and o.status != 'Cancelled'   -- removed 2023-05, marketing wants cancellations
        and p.category is not null
  ) b
) x
group by 1, 2, 3, 4, 5
) y
order by rpt_month desc, gross_revenue desc
