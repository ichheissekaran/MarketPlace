WITH packed AS (
  SELECT o.order_id,o.customer_id,o.seller_id,o.order_ts,o.distance_km,o.payment_type,o.order_value,o.item_count,o.weather,o.late_delivery,
    MAX(CASE WHEN e.event_type='packed' THEN (julianday(e.event_ts)-julianday(o.order_ts))*24 END) pack_hours
  FROM orders o LEFT JOIN delivery_events e ON e.order_id=o.order_id
  GROUP BY o.order_id
), hist AS (
  SELECT p.*,
    CAST(strftime('%H',p.order_ts) AS INTEGER) order_hour,
    CAST(strftime('%w',p.order_ts) AS INTEGER) order_weekday,
    ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY order_ts)-1 customer_prior_orders,
    COALESCE(AVG(order_value) OVER(PARTITION BY customer_id ORDER BY order_ts ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING),0) customer_prior_aov,
    ROW_NUMBER() OVER(PARTITION BY seller_id ORDER BY order_ts)-1 seller_prior_orders,
    COALESCE(AVG(late_delivery) OVER(PARTITION BY seller_id ORDER BY order_ts ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING),0) seller_prior_late_rate,
    COALESCE(AVG(pack_hours) OVER(PARTITION BY seller_id ORDER BY order_ts ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING),0) seller_prior_pack_hours
  FROM packed p
)
SELECT h.order_id,h.order_ts,h.customer_id,h.seller_id,h.distance_km,h.payment_type,h.order_value,h.item_count,h.weather,h.order_hour,h.order_weekday,
  h.customer_prior_orders,h.customer_prior_aov,h.seller_prior_orders,h.seller_prior_late_rate,h.seller_prior_pack_hours,
  s.seller_tier,s.promised_handling_hours,c.segment AS customer_segment,h.late_delivery
FROM hist h JOIN sellers s USING(seller_id) JOIN customers c USING(customer_id)
ORDER BY h.order_ts;
