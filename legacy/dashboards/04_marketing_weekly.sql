-- Marketing Weekly dashboard (Marketing). Source: legacy_revenue_report
select
    rpt_month,
    sum(gross_revenue) as revenue,
    sum(units_sold) as units,
    round(sum(cancel_rate_pct * items_cnt) / sum(items_cnt), 1) as cancel_rate_pct,
    round(avg(net_margin_pct), 2) as net_margin_pct
from `de-portfolio-marri.commerce_core_legacy.legacy_revenue_report`
group by rpt_month
