PRAGMA foreign_keys=ON;
CREATE TABLE customers(customer_id INTEGER PRIMARY KEY, signup_date TEXT NOT NULL, city TEXT NOT NULL, segment TEXT NOT NULL, lifetime_orders INTEGER DEFAULT 0 CHECK(lifetime_orders>=0));
CREATE TABLE sellers(seller_id INTEGER PRIMARY KEY, signup_date TEXT NOT NULL, seller_tier TEXT NOT NULL, city TEXT NOT NULL, promised_handling_hours INTEGER NOT NULL CHECK(promised_handling_hours>0));
CREATE TABLE products(product_id INTEGER PRIMARY KEY, category TEXT NOT NULL, weight_kg REAL NOT NULL CHECK(weight_kg>0), price REAL NOT NULL CHECK(price>0));
CREATE TABLE orders(order_id INTEGER PRIMARY KEY, customer_id INTEGER NOT NULL, seller_id INTEGER NOT NULL, order_ts TEXT NOT NULL, promised_delivery_ts TEXT NOT NULL, actual_delivery_ts TEXT, distance_km REAL NOT NULL, payment_type TEXT NOT NULL, order_value REAL NOT NULL, item_count INTEGER NOT NULL, weather TEXT NOT NULL, late_delivery INTEGER NOT NULL CHECK(late_delivery IN(0,1)), FOREIGN KEY(customer_id) REFERENCES customers, FOREIGN KEY(seller_id) REFERENCES sellers);
CREATE TABLE order_items(order_id INTEGER NOT NULL, product_id INTEGER NOT NULL, quantity INTEGER NOT NULL CHECK(quantity>0), unit_price REAL NOT NULL CHECK(unit_price>0), PRIMARY KEY(order_id,product_id), FOREIGN KEY(order_id) REFERENCES orders, FOREIGN KEY(product_id) REFERENCES products);
CREATE TABLE delivery_events(event_id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL, event_ts TEXT NOT NULL, event_type TEXT NOT NULL, hub_city TEXT, FOREIGN KEY(order_id) REFERENCES orders);
CREATE TABLE returns(return_id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL UNIQUE, return_ts TEXT NOT NULL, reason TEXT NOT NULL, refund_amount REAL NOT NULL CHECK(refund_amount>=0), FOREIGN KEY(order_id) REFERENCES orders);
CREATE TABLE support_cases(case_id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL, opened_ts TEXT NOT NULL, issue_type TEXT NOT NULL, resolved_hours REAL NOT NULL, FOREIGN KEY(order_id) REFERENCES orders);
CREATE INDEX idx_orders_ts ON orders(order_ts);
CREATE INDEX idx_orders_seller_ts ON orders(seller_id,order_ts);
CREATE INDEX idx_orders_customer_ts ON orders(customer_id,order_ts);
CREATE INDEX idx_events_order_ts ON delivery_events(order_id,event_ts);
CREATE INDEX idx_returns_order ON returns(order_id);
CREATE VIEW seller_daily_kpis AS
  SELECT seller_id,date(order_ts) AS order_date,COUNT(*) orders,SUM(order_value) gmv,AVG(late_delivery) late_rate
  FROM orders GROUP BY seller_id,date(order_ts);
