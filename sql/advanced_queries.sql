-- Q01 Monthly marketplace KPIs with month-over-month growth
WITH m AS (SELECT substr(order_ts,1,7) month,COUNT(*) orders,SUM(order_value) gmv,AVG(late_delivery) late_rate FROM orders GROUP BY 1)
SELECT *,ROUND(100.0*(gmv-LAG(gmv) OVER(ORDER BY month))/NULLIF(LAG(gmv) OVER(ORDER BY month),0),2) mom_gmv_pct FROM m ORDER BY month;

-- Q02 Seller rolling 30-order late rate using window frames
SELECT order_id,seller_id,order_ts,late_delivery,
  AVG(late_delivery) OVER(PARTITION BY seller_id ORDER BY order_ts ROWS BETWEEN 30 PRECEDING AND 1 PRECEDING) seller_prior_30_late_rate
FROM orders ORDER BY seller_id,order_ts;

-- Q03 Seller percentile risk bands with NTILE
WITH s AS (SELECT seller_id,COUNT(*) orders,AVG(late_delivery) late_rate,AVG(order_value) aov FROM orders GROUP BY seller_id HAVING COUNT(*)>=20)
SELECT *,NTILE(10) OVER(ORDER BY late_rate) late_risk_decile FROM s ORDER BY late_risk_decile DESC,late_rate DESC;

-- Q04 Customer order cohorts and monthly repeat rate
WITH first_order AS (SELECT customer_id,substr(MIN(order_ts),1,7) cohort FROM orders GROUP BY customer_id),
activity AS (SELECT DISTINCT customer_id,substr(order_ts,1,7) activity_month FROM orders),
c AS (SELECT f.cohort,a.activity_month,COUNT(*) active_customers FROM first_order f JOIN activity a USING(customer_id) GROUP BY 1,2)
SELECT cohort,activity_month,active_customers,FIRST_VALUE(active_customers) OVER(PARTITION BY cohort ORDER BY activity_month) cohort_size,
  ROUND(1.0*active_customers/FIRST_VALUE(active_customers) OVER(PARTITION BY cohort ORDER BY activity_month),3) retention FROM c ORDER BY cohort,activity_month;

-- Q05 Delivery stage durations with LAG
WITH e AS (SELECT order_id,event_type,event_ts,LAG(event_ts) OVER(PARTITION BY order_id ORDER BY event_ts) prior_ts FROM delivery_events)
SELECT event_type,COUNT(*) events,AVG((julianday(event_ts)-julianday(prior_ts))*24) avg_hours_from_prior FROM e WHERE prior_ts IS NOT NULL GROUP BY event_type;

-- Q06 Recursive calendar date spine and zero-order days
WITH RECURSIVE dates(d) AS (SELECT date(MIN(order_ts)) FROM orders UNION ALL SELECT date(d,'+1 day') FROM dates WHERE d<(SELECT date(MAX(order_ts)) FROM orders)),
daily AS (SELECT date(order_ts) d,COUNT(*) orders,SUM(order_value) gmv FROM orders GROUP BY 1)
SELECT dates.d,COALESCE(daily.orders,0) orders,COALESCE(daily.gmv,0) gmv FROM dates LEFT JOIN daily USING(d);

-- Q07 Return and support burden by seller
SELECT o.seller_id,COUNT(*) orders,COUNT(DISTINCT r.return_id) returns,COUNT(DISTINCT c.case_id) support_cases,
  ROUND(1.0*COUNT(DISTINCT r.return_id)/COUNT(*),4) return_rate,ROUND(1.0*COUNT(DISTINCT c.case_id)/COUNT(*),4) case_rate
FROM orders o LEFT JOIN returns r USING(order_id) LEFT JOIN support_cases c USING(order_id) GROUP BY o.seller_id ORDER BY return_rate DESC;

-- Q08 RFM customer segmentation with quartiles
WITH x AS (SELECT customer_id,julianday((SELECT MAX(order_ts) FROM orders))-julianday(MAX(order_ts)) recency,COUNT(*) frequency,SUM(order_value) monetary FROM orders GROUP BY customer_id),
s AS (SELECT *,5-NTILE(4) OVER(ORDER BY recency) r_score,NTILE(4) OVER(ORDER BY frequency) f_score,NTILE(4) OVER(ORDER BY monetary) m_score FROM x)
SELECT *,printf('%d%d%d',r_score,f_score,m_score) rfm_code FROM s ORDER BY monetary DESC;

-- Q09 Products commonly purchased together
SELECT a.product_id product_a,b.product_id product_b,COUNT(*) pair_orders
FROM order_items a JOIN order_items b ON a.order_id=b.order_id AND a.product_id<b.product_id
GROUP BY 1,2 HAVING COUNT(*)>=8 ORDER BY pair_orders DESC LIMIT 100;

-- Q10 Late rate by weather and distance decile
WITH x AS (SELECT *,NTILE(10) OVER(ORDER BY distance_km) distance_decile FROM orders)
SELECT weather,distance_decile,COUNT(*) orders,AVG(late_delivery) late_rate FROM x GROUP BY 1,2 ORDER BY 1,2;

-- Q11 Seller consecutive late-delivery streaks (gaps and islands)
WITH x AS (SELECT seller_id,order_id,order_ts,late_delivery,ROW_NUMBER() OVER(PARTITION BY seller_id ORDER BY order_ts)-ROW_NUMBER() OVER(PARTITION BY seller_id,late_delivery ORDER BY order_ts) grp FROM orders),
streaks AS (SELECT seller_id,late_delivery,grp,COUNT(*) streak,MIN(order_ts) start_ts,MAX(order_ts) end_ts FROM x GROUP BY 1,2,3)
SELECT * FROM streaks WHERE late_delivery=1 ORDER BY streak DESC LIMIT 100;

-- Q12 Latest order per customer
SELECT * FROM (SELECT o.*,ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY order_ts DESC) rn FROM orders o) WHERE rn=1;

-- Q13 Seller weighted quality score
WITH k AS (SELECT o.seller_id,COUNT(*) orders,AVG(o.late_delivery) late_rate,AVG(CASE WHEN r.return_id IS NOT NULL THEN 1.0 ELSE 0 END) return_rate,AVG(CASE WHEN c.case_id IS NOT NULL THEN 1.0 ELSE 0 END) support_rate FROM orders o LEFT JOIN returns r USING(order_id) LEFT JOIN support_cases c USING(order_id) GROUP BY o.seller_id)
SELECT *,ROUND(100*(1-.55*late_rate-.30*return_rate-.15*support_rate),2) quality_score FROM k ORDER BY quality_score;

-- Q14 Category economics
SELECT p.category,COUNT(DISTINCT oi.order_id) orders,SUM(oi.quantity*oi.unit_price) gmv,AVG(o.late_delivery) late_rate,AVG(CASE WHEN r.return_id IS NOT NULL THEN 1.0 ELSE 0 END) return_rate
FROM order_items oi JOIN products p USING(product_id) JOIN orders o USING(order_id) LEFT JOIN returns r USING(order_id) GROUP BY p.category ORDER BY gmv DESC;

-- Q15 Customer value concentration
WITH c AS (SELECT customer_id,SUM(order_value) spend FROM orders GROUP BY customer_id),x AS (SELECT *,SUM(spend) OVER(ORDER BY spend DESC) cumulative_spend,SUM(spend) OVER() total_spend,ROW_NUMBER() OVER(ORDER BY spend DESC) rn,COUNT(*) OVER() n FROM c)
SELECT * FROM x WHERE rn<=n*.1 ORDER BY spend DESC;

-- Q16 Query-plan demonstration
EXPLAIN QUERY PLAN SELECT seller_id,COUNT(*) FROM orders WHERE order_ts>='2025-10-01' GROUP BY seller_id;

-- Q17 Pre-order seller historical metrics using window frames
SELECT order_id,seller_id,order_ts,
  AVG(late_delivery) OVER(PARTITION BY seller_id ORDER BY order_ts ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) prior_seller_late_rate,
  ROW_NUMBER() OVER(PARTITION BY seller_id ORDER BY order_ts)-1 prior_seller_orders
FROM orders ORDER BY seller_id,order_ts LIMIT 5000;

-- Q18 Refund exposure by reason
SELECT reason,COUNT(*) returns,SUM(refund_amount) refund_amount,AVG(refund_amount) avg_refund FROM returns GROUP BY reason ORDER BY refund_amount DESC;
