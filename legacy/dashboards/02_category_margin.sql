-- Category Margin dashboard (Merchandising). Source: legacy_revenue_report
select
    rpt_month,
    category_group,
    category,
    sum(gross_revenue) as revenue,
    round(avg(margin_pct), 2) as margin_pct,
    round(avg(product_margin_pct), 2) as product_margin_pct
from `de-portfolio-marri.commerce_core_legacy.legacy_revenue_report`
group by rpt_month, category_group, category
