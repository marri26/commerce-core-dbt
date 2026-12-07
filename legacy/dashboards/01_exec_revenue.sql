-- Exec Revenue dashboard (Finance). Source: legacy_revenue_report
select
    rpt_month,
    sum(net_revenue) as revenue,
    sum(orders_cnt) as orders,
    round(sum(net_revenue) / sum(orders_cnt), 2) as aov,
    round(sum(margin_amt), 2) as margin
from `de-portfolio-marri.commerce_core_legacy.legacy_revenue_report`
where rpt_month >= date_sub(date_trunc(current_date(), month), interval 12 month)
group by rpt_month
