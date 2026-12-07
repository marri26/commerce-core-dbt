-- Country Sales dashboard (Sales). Source: legacy_revenue_report
select
    region,
    country,
    sum(booked_revenue) as booked_revenue,
    sum(case when is_current_month = 1 then booked_revenue else 0 end) as booked_revenue_mtd,
    sum(items_cnt) as items
from `de-portfolio-marri.commerce_core_legacy.legacy_revenue_report`
group by region, country
