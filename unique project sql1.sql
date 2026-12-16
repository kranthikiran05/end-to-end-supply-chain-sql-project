create database ete_spply;
use ete_spply;

-- ============================================================================
-- STEP 1: FIX COLUMN TYPES (Needed before adding Primary / Foreign Keys)
-- When Workbench imports CSVs automatically, IDs or dates often become TEXT/VARCHAR
-- ============================================================================

ALTER TABLE categories MODIFY COLUMN category_id INT NOT NULL;
ALTER TABLE warehouses MODIFY COLUMN warehouse_id INT NOT NULL;
ALTER TABLE suppliers MODIFY COLUMN supplier_id INT NOT NULL;
ALTER TABLE products MODIFY COLUMN product_id INT NOT NULL, MODIFY COLUMN category_id INT, MODIFY COLUMN supplier_id INT;
ALTER TABLE customers MODIFY COLUMN customer_id INT NOT NULL;
ALTER TABLE orders MODIFY COLUMN order_id VARCHAR(20) NOT NULL, MODIFY COLUMN customer_id INT;
ALTER TABLE order_items MODIFY COLUMN order_item_id INT NOT NULL, MODIFY COLUMN order_id VARCHAR(20), MODIFY COLUMN product_id INT;
ALTER TABLE inventory MODIFY COLUMN inventory_id INT NOT NULL, MODIFY COLUMN product_id INT, MODIFY COLUMN warehouse_id INT;
ALTER TABLE shipment MODIFY COLUMN shipment_id VARCHAR(20) NOT NULL, MODIFY COLUMN order_id VARCHAR(20), MODIFY COLUMN warehouse_id INT;
ALTER TABLE risk_events MODIFY COLUMN risk_event_id VARCHAR(20) NOT NULL, MODIFY COLUMN shipment_id VARCHAR(20), MODIFY COLUMN warehouse_id INT, MODIFY COLUMN supplier_id INT, MODIFY COLUMN product_id INT;

-- ============================================================================
-- STEP 2: ADD PRIMARY KEYS TO ALL 10 TABLES
-- ============================================================================

ALTER TABLE categories ADD PRIMARY KEY (category_id);
ALTER TABLE warehouses ADD PRIMARY KEY (warehouse_id);
ALTER TABLE suppliers ADD PRIMARY KEY (supplier_id);
ALTER TABLE products ADD PRIMARY KEY (product_id);
ALTER TABLE customers ADD PRIMARY KEY (customer_id);
ALTER TABLE orders ADD PRIMARY KEY (order_id);
ALTER TABLE order_items ADD PRIMARY KEY (order_item_id);
ALTER TABLE inventory ADD PRIMARY KEY (inventory_id);
ALTER TABLE shipment ADD PRIMARY KEY (shipment_id);
ALTER TABLE risk_events ADD PRIMARY KEY (risk_event_id);

-- ============================================================================
-- STEP 3: CONNECT ALL RELATIONSHIPS USING FOREIGN KEYS (For ER Diagram)
-- ============================================================================

-- Products <-> Categories & Suppliers
ALTER TABLE products
    ADD CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES categories(category_id),
    ADD CONSTRAINT fk_products_supplier FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id);

-- Orders <-> Customers
ALTER TABLE orders
    ADD CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id);

-- Order Items <-> Orders & Products
ALTER TABLE order_items
    ADD CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    ADD CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES products(product_id);

-- Inventory <-> Products & Warehouses
ALTER TABLE inventory
    ADD CONSTRAINT fk_inventory_product FOREIGN KEY (product_id) REFERENCES products(product_id),
    ADD CONSTRAINT fk_inventory_warehouse FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id);

-- Shipment <-> Orders & Warehouses
ALTER TABLE shipment
    ADD CONSTRAINT fk_shipment_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    ADD CONSTRAINT fk_shipment_warehouse FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id);

-- Risk Events <-> Shipment, Warehouses, Suppliers & Products
ALTER TABLE risk_events
    ADD CONSTRAINT fk_risk_shipment FOREIGN KEY (shipment_id) REFERENCES shipment(shipment_id),
    ADD CONSTRAINT fk_risk_warehouse FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id),
    ADD CONSTRAINT fk_risk_supplier FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
    ADD CONSTRAINT fk_risk_product FOREIGN KEY (product_id) REFERENCES products(product_id);
    
    
-- ============================================================================
-- Q1. How many total orders do we have, and what is the total revenue?
-- Answer: There are 15,000 orders generating 785,917,871.52 in total final_amount.
-- ============================================================================

-- 1. Using Basic Function
SELECT COUNT(*) AS total_orders, SUM(final_amount) AS total_revenue
FROM orders;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT order_status, COUNT(*) AS order_count, SUM(final_amount) AS revenue
FROM orders
GROUP BY order_status
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_big_orders AS
SELECT order_id, final_amount
FROM orders
WHERE final_amount > (SELECT AVG(final_amount) FROM orders);

SELECT COUNT(*) AS big_order_count, SUM(final_amount) AS big_order_revenue
FROM (SELECT * FROM v_big_orders) AS temp;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_total_orders()
BEGIN
    WITH order_cte AS (
        SELECT order_id, final_amount FROM orders
    )
    SELECT COUNT(*) AS total_orders, SUM(final_amount) AS total_revenue
    FROM order_cte;
END //
DELIMITER ;
CALL sp_total_orders();


-- ============================================================================
-- Q2. What is the lowest and highest product selling price?
-- Answer: The lowest selling_price is 23.00 and the highest is 164,375.84.
-- ============================================================================

-- 1. Using Basic Function
SELECT MIN(selling_price) AS lowest_price, MAX(selling_price) AS highest_price
FROM products;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT category_id, MAX(selling_price) AS top_price
FROM products
GROUP BY category_id
ORDER BY top_price DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_expensive_products AS
SELECT product_name, selling_price
FROM products
WHERE selling_price > (SELECT AVG(selling_price) FROM products);

SELECT product_name, selling_price
FROM (SELECT * FROM v_expensive_products) AS temp
LIMIT 5;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_price_range()
BEGIN
    WITH price_cte AS (
        SELECT selling_price FROM products
    )
    SELECT MIN(selling_price) AS lowest_price, MAX(selling_price) AS highest_price
    FROM price_cte;
END //
DELIMITER ;
CALL sp_price_range();


-- ============================================================================
-- Q3. How many customers do we have in each state?
-- Answer: There are 5,000 customers across India, distributed across states.
-- ============================================================================

-- 1. Using Basic Function
SELECT COUNT(*) AS total_customers, COUNT(DISTINCT state) AS total_states
FROM customers;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT state, COUNT(*) AS customer_count
FROM customers
GROUP BY state
ORDER BY customer_count DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_state_customers AS
SELECT state, COUNT(*) AS customer_count
FROM customers
GROUP BY state;

SELECT state, customer_count
FROM (SELECT * FROM v_state_customers) AS temp
WHERE customer_count > (SELECT AVG(customer_count) FROM v_state_customers);

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_customers_by_state()
BEGIN
    WITH cust_cte AS (
        SELECT state, COUNT(*) AS customer_count
        FROM customers
        GROUP BY state
    )
    SELECT state, customer_count
    FROM cust_cte
    ORDER BY customer_count DESC
    LIMIT 5;
END //
DELIMITER ;
CALL sp_customers_by_state();


-- ============================================================================
-- Q4. Which warehouses have the highest storage capacity?
-- Answer: Total capacity across 25 warehouses is 4,490,478, led by Patna Warehouse (285,219).
-- ============================================================================

-- 1. Using Basic Function
SELECT SUM(storage_capacity) AS total_capacity, MAX(storage_capacity) AS largest_warehouse
FROM warehouses;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT warehouse_type, SUM(storage_capacity) AS type_capacity
FROM warehouses
GROUP BY warehouse_type
ORDER BY type_capacity DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_large_warehouses AS
SELECT warehouse_name, storage_capacity
FROM warehouses
WHERE storage_capacity > (SELECT AVG(storage_capacity) FROM warehouses);

SELECT warehouse_name, storage_capacity
FROM (SELECT * FROM v_large_warehouses) AS temp;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_top_warehouses()
BEGIN
    WITH wh_cte AS (
        SELECT warehouse_name, city, storage_capacity FROM warehouses
    )
    SELECT warehouse_name, city, storage_capacity
    FROM wh_cte
    ORDER BY storage_capacity DESC
    LIMIT 5;
END //
DELIMITER ;
CALL sp_top_warehouses();


-- ============================================================================
-- Q5. Which suppliers have the fastest delivery lead time?
-- Answer: The fastest supplier lead time is 2 days, and the overall average is 14.2 days.
-- ============================================================================

-- 1. Using Basic Function
SELECT MIN(lead_time_days) AS fastest_days, ROUND(AVG(lead_time_days), 1) AS avg_days
FROM suppliers;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT country, ROUND(AVG(lead_time_days), 1) AS avg_lead_days
FROM suppliers
GROUP BY country
ORDER BY avg_lead_days ASC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_fast_suppliers AS
SELECT supplier_name, lead_time_days
FROM suppliers
WHERE lead_time_days < (SELECT AVG(lead_time_days) FROM suppliers);

SELECT supplier_name, lead_time_days
FROM (SELECT * FROM v_fast_suppliers) AS temp
LIMIT 5;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_fast_suppliers()
BEGIN
    WITH sup_cte AS (
        SELECT supplier_name, lead_time_days FROM suppliers
    )
    SELECT supplier_name, lead_time_days
    FROM sup_cte
    ORDER BY lead_time_days ASC
    LIMIT 5;
END //
DELIMITER ;
CALL sp_fast_suppliers();


-- ============================================================================
-- Q6. How many inventory records are at or below their reorder level?
-- Answer: There are 1,797 inventory rows where available_stock <= reorder_level.
-- ============================================================================

-- 1. Using Basic Function
SELECT COUNT(*) AS low_stock_items
FROM inventory
WHERE available_stock <= reorder_level;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT warehouse_id, COUNT(*) AS low_items_count
FROM inventory
WHERE available_stock <= reorder_level
GROUP BY warehouse_id
ORDER BY low_items_count DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_low_stock AS
SELECT product_id, warehouse_id, available_stock, reorder_level
FROM inventory
WHERE available_stock <= reorder_level;

SELECT product_id, available_stock
FROM (SELECT * FROM v_low_stock) AS temp
WHERE available_stock < (SELECT AVG(reorder_level) FROM inventory);

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_low_stock_list()
BEGIN
    WITH stock_cte AS (
        SELECT product_id, warehouse_id, available_stock, reorder_level
        FROM inventory
        WHERE available_stock <= reorder_level
    )
    SELECT * FROM stock_cte LIMIT 10;
END //
DELIMITER ;
CALL sp_low_stock_list();


-- ============================================================================
-- Q7. How many units of products have been sold in total?
-- Answer: A total of 134,761 units have been sold across all order items (average 3.0 per row).
-- ============================================================================

-- 1. Using Basic Function
SELECT SUM(quantity) AS total_units_sold, ROUND(AVG(quantity), 2) AS avg_units_per_row
FROM order_items;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT product_id, SUM(quantity) AS units_sold
FROM order_items
GROUP BY product_id
ORDER BY units_sold DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_product_sales AS
SELECT product_id, SUM(quantity) AS units_sold
FROM order_items
GROUP BY product_id;

SELECT product_id, units_sold
FROM (SELECT * FROM v_product_sales) AS temp
WHERE units_sold > (SELECT AVG(units_sold) FROM v_product_sales);

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_top_sold_products()
BEGIN
    WITH sales_cte AS (
        SELECT product_id, SUM(quantity) AS units_sold
        FROM order_items
        GROUP BY product_id
    )
    SELECT product_id, units_sold
    FROM sales_cte
    ORDER BY units_sold DESC
    LIMIT 5;
END //
DELIMITER ;
CALL sp_top_sold_products();


-- ============================================================================
-- Q8. Which shipping partners handle the most shipments?
-- Answer: Out of 15,000 shipments across 8 partners, Delhivery leads with 4,547 shipments.
-- ============================================================================

-- 1. Using Basic Function
SELECT COUNT(*) AS total_shipments, COUNT(DISTINCT shipping_partner) AS total_partners
FROM shipment;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT shipping_partner, COUNT(*) AS shipment_count
FROM shipment
GROUP BY shipping_partner
ORDER BY shipment_count DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_partner_usage AS
SELECT shipping_partner, COUNT(*) AS shipment_count
FROM shipment
GROUP BY shipping_partner;

SELECT shipping_partner, shipment_count
FROM (SELECT * FROM v_partner_usage) AS temp
WHERE shipment_count >= (SELECT AVG(shipment_count) FROM v_partner_usage);

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_partner_counts()
BEGIN
    WITH partner_cte AS (
        SELECT shipping_partner, COUNT(*) AS shipment_count
        FROM shipment
        GROUP BY shipping_partner
    )
    SELECT shipping_partner, shipment_count
    FROM partner_cte
    ORDER BY shipment_count DESC;
END //
DELIMITER ;
CALL sp_partner_counts();


-- ============================================================================
-- Q9. What is the total and average shipping cost?
-- Answer: Total shipping cost is 7,878,857.79 and average shipping cost is 525.26 per shipment.
-- ============================================================================

-- 1. Using Basic Function
SELECT ROUND(SUM(shipping_cost), 2) AS total_shipping, ROUND(AVG(shipping_cost), 2) AS avg_shipping
FROM shipment;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT shipping_partner, ROUND(SUM(shipping_cost), 2) AS total_cost
FROM shipment
GROUP BY shipping_partner
ORDER BY total_cost DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_shipping_spend AS
SELECT shipping_partner, SUM(shipping_cost) AS total_cost
FROM shipment
GROUP BY shipping_partner;

SELECT shipping_partner, total_cost
FROM (SELECT * FROM v_shipping_spend) AS temp
WHERE total_cost > (SELECT AVG(total_cost) FROM v_shipping_spend);

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_shipping_costs()
BEGIN
    WITH cost_cte AS (
        SELECT shipping_partner, ROUND(SUM(shipping_cost), 2) AS total_cost
        FROM shipment
        GROUP BY shipping_partner
    )
    SELECT shipping_partner, total_cost
    FROM cost_cte
    ORDER BY total_cost DESC;
END //
DELIMITER ;
CALL sp_shipping_costs();


USE supply_chain_db;

-- ============================================================================
-- Q10. How many days does a shipment take on average to arrive, and which partners are fastest?
-- Answer: Delivered shipments average 5.1 days overall, with India Post and Shadowfax fastest at 5.01 days.
-- ============================================================================

-- 1. Using Basic Function
SELECT 
    COUNT(delivery_days) AS delivered_count,
    ROUND(AVG(delivery_days), 2) AS avg_delivery_days,
    MIN(delivery_days) AS fastest_delivery,
    MAX(delivery_days) AS slowest_delivery
FROM shipment
WHERE actual_delivery_date IS NOT NULL;

-- 2. Using Clauses (GROUP BY, HAVING, LIMIT)
SELECT 
    shipping_partner,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(delivery_days), 2) AS avg_days,
    ROUND(AVG(shipping_cost), 2) AS avg_cost
FROM shipment
WHERE delivery_days IS NOT NULL
GROUP BY shipping_partner
HAVING COUNT(*) >= 200
ORDER BY avg_days ASC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_partner_delivery_stats AS
SELECT 
    shipping_partner,
    COUNT(*) AS total_delivered,
    ROUND(AVG(delivery_days), 2) AS avg_days
FROM shipment
WHERE delivery_days IS NOT NULL
GROUP BY shipping_partner;

SELECT d.shipping_partner, d.total_delivered, d.avg_days
FROM (SELECT * FROM v_partner_delivery_stats) AS d
WHERE d.avg_days <= (SELECT AVG(delivery_days) FROM shipment WHERE delivery_days IS NOT NULL)
ORDER BY d.avg_days ASC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_delivery_speed_report(IN max_avg_days DECIMAL(4,2))
BEGIN
    WITH speed_cte AS (
        SELECT 
            shipping_partner,
            COUNT(*) AS deliveries,
            ROUND(AVG(delivery_days), 2) AS avg_days,
            ROUND(AVG(delivery_rating), 2) AS avg_rating
        FROM shipment
        WHERE delivery_days IS NOT NULL
        GROUP BY shipping_partner
    )
    SELECT shipping_partner, deliveries, avg_days, avg_rating
    FROM speed_cte
    WHERE avg_days <= max_avg_days
    ORDER BY avg_days ASC;
END //
DELIMITER ;
CALL sp_delivery_speed_report(5.15);


-- ============================================================================
-- Q11. Which supply chain risk categories and severities cause the highest financial loss?
-- Answer: Logistics Critical risks lead with 25,825,032 in estimated loss across 83 events.
-- ============================================================================

-- 1. Using Basic Function
SELECT 
    COUNT(*) AS total_events,
    SUM(estimated_loss) AS total_loss,
    ROUND(AVG(estimated_loss), 2) AS avg_loss_per_event
FROM risk_events;

-- 2. Using Clauses (GROUP BY, HAVING, LIMIT)
SELECT 
    risk_category,
    severity,
    COUNT(*) AS event_count,
    SUM(estimated_loss) AS total_loss
FROM risk_events
GROUP BY risk_category, severity
HAVING SUM(estimated_loss) > 5000000
ORDER BY total_loss DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_risk_category_loss AS
SELECT 
    risk_category,
    severity,
    COUNT(*) AS event_count,
    SUM(estimated_loss) AS total_loss
FROM risk_events
GROUP BY risk_category, severity;

SELECT d.risk_category, d.severity, d.event_count, d.total_loss
FROM (SELECT * FROM v_risk_category_loss) AS d
WHERE d.total_loss > (SELECT AVG(total_loss) FROM v_risk_category_loss)
ORDER BY d.total_loss DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_risk_by_severity(IN target_severity VARCHAR(30))
BEGIN
    WITH risk_cte AS (
        SELECT 
            risk_category,
            risk_type,
            COUNT(*) AS event_count,
            SUM(estimated_loss) AS total_loss
        FROM risk_events
        WHERE severity = target_severity
        GROUP BY risk_category, risk_type
    )
    SELECT risk_category, risk_type, event_count, total_loss
    FROM risk_cte
    ORDER BY total_loss DESC
    LIMIT 5;
END //
DELIMITER ;
CALL sp_risk_by_severity('Critical');


-- ============================================================================
-- Q12. How many products and total sales revenue does each category generate?
-- Answer: Electronics leads category sales with 87,685,100.87, followed by Appliances (78,690,926.06).
-- ============================================================================

-- 1. Using Basic Function
SELECT 
    COUNT(DISTINCT p.category_id) AS total_categories,
    COUNT(DISTINCT p.product_id) AS total_products,
    ROUND(SUM(oi.line_total), 2) AS total_item_revenue
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id;

-- 2. Using Clauses (GROUP BY, HAVING, LIMIT)
SELECT 
    c.category_name,
    COUNT(DISTINCT p.product_id) AS product_count,
    SUM(oi.quantity) AS units_sold,
    ROUND(SUM(oi.line_total), 2) AS total_revenue
FROM categories c
JOIN products p ON c.category_id = p.category_id
JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY c.category_id, c.category_name
HAVING SUM(oi.line_total) > 40000000
ORDER BY total_revenue DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_category_performance AS
SELECT 
    c.category_name,
    COUNT(DISTINCT p.product_id) AS product_count,
    ROUND(SUM(oi.line_total), 2) AS total_revenue
FROM categories c
JOIN products p ON c.category_id = p.category_id
JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY c.category_id, c.category_name;

SELECT d.category_name, d.product_count, d.total_revenue
FROM (SELECT * FROM v_category_performance) AS d
WHERE d.total_revenue > (SELECT AVG(total_revenue) FROM v_category_performance)
ORDER BY d.total_revenue DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_top_categories_by_revenue(IN top_n INT)
BEGIN
    WITH cat_cte AS (
        SELECT 
            c.category_name,
            COUNT(DISTINCT p.product_id) AS product_count,
            SUM(oi.quantity) AS units_sold,
            ROUND(SUM(oi.line_total), 2) AS total_revenue
        FROM categories c
        JOIN products p ON c.category_id = p.category_id
        JOIN order_items oi ON p.product_id = oi.product_id
        GROUP BY c.category_id, c.category_name
    )
    SELECT category_name, product_count, units_sold, total_revenue
    FROM cat_cte
    ORDER BY total_revenue DESC
    LIMIT top_n;
END //
DELIMITER ;
CALL sp_top_categories_by_revenue(5);


-- ============================================================================
-- Q13. Who are our top 5 highest-spending customers, and how many orders did they place?
-- Answer: Balhaar Ranganathan (ID 4255) ranks #1 with 19 orders totaling 1,130,989.89.
-- ============================================================================

-- 1. Using Basic Function
SELECT 
    COUNT(DISTINCT customer_id) AS active_buyers,
    ROUND(AVG(final_amount), 2) AS avg_order_value,
    MAX(final_amount) AS highest_single_order
FROM orders
WHERE order_status <> 'Cancelled';

-- 2. Using Clauses (GROUP BY, HAVING, LIMIT)
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.loyalty_level,
    COUNT(o.order_id) AS total_orders,
    ROUND(SUM(o.final_amount), 2) AS total_spent
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name, c.loyalty_level
HAVING COUNT(o.order_id) >= 10
ORDER BY total_spent DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_customer_lifetime_spend AS
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    COUNT(o.order_id) AS total_orders,
    ROUND(SUM(o.final_amount), 2) AS total_spent
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name;

SELECT d.customer_name, d.total_orders, d.total_spent
FROM (SELECT * FROM v_customer_lifetime_spend) AS d
WHERE d.total_spent > (SELECT AVG(total_spent) FROM v_customer_lifetime_spend)
ORDER BY d.total_spent DESC
LIMIT 5;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_top_customers_by_loyalty(IN loy_level VARCHAR(30))
BEGIN
    WITH buyer_cte AS (
        SELECT 
            c.customer_id,
            CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
            c.loyalty_level,
            COUNT(o.order_id) AS total_orders,
            ROUND(SUM(o.final_amount), 2) AS total_spent
        FROM customers c
        JOIN orders o ON c.customer_id = o.customer_id
        WHERE c.loyalty_level = loy_level
        GROUP BY c.customer_id, c.first_name, c.last_name, c.loyalty_level
    )
    SELECT customer_id, customer_name, total_orders, total_spent
    FROM buyer_cte
    ORDER BY total_spent DESC
    LIMIT 5;
END //
DELIMITER ;
CALL sp_top_customers_by_loyalty('Gold');


-- ============================================================================
-- Q14. How many orders and how much revenue were generated each year?
-- Answer: 2025 peaked with 7,424 orders and 391,626,017.16 in revenue.
-- ============================================================================

-- 1. Using Basic Function
SELECT 
    MIN(YEAR(order_date)) AS start_year,
    MAX(YEAR(order_date)) AS end_year,
    COUNT(*) AS total_orders,
    ROUND(SUM(final_amount), 2) AS total_revenue
FROM orders;

-- 2. Using Clauses (GROUP BY, HAVING, LIMIT)
SELECT 
    YEAR(order_date) AS order_year,
    COUNT(*) AS order_count,
    ROUND(SUM(final_amount), 2) AS yearly_revenue,
    ROUND(AVG(final_amount), 2) AS avg_order_value
FROM orders
GROUP BY YEAR(order_date)
HAVING COUNT(*) > 1000
ORDER BY order_year ASC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_yearly_performance AS
SELECT 
    YEAR(order_date) AS order_year,
    COUNT(*) AS order_count,
    ROUND(SUM(final_amount), 2) AS yearly_revenue
FROM orders
GROUP BY YEAR(order_date);

SELECT d.order_year, d.order_count, d.yearly_revenue
FROM (SELECT * FROM v_yearly_performance) AS d
WHERE d.yearly_revenue >= (SELECT AVG(yearly_revenue) FROM v_yearly_performance)
ORDER BY d.order_year;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_yearly_sales_summary()
BEGIN
    WITH year_cte AS (
        SELECT 
            YEAR(order_date) AS order_year,
            COUNT(*) AS order_count,
            ROUND(SUM(final_amount), 2) AS yearly_revenue
        FROM orders
        GROUP BY YEAR(order_date)
    )
    SELECT order_year, order_count, yearly_revenue
    FROM year_cte
    ORDER BY order_year ASC;
END //
DELIMITER ;
CALL sp_yearly_sales_summary();


-- ============================================================================
-- Q15. Which shipping partners and priorities have the most undelivered shipments?
-- Answer: Out of 3,972 undelivered shipments, Delhivery has the most pending (1,178).
-- ============================================================================

-- 1. Using Basic Function
SELECT 
    COUNT(*) AS total_shipments,
    SUM(CASE WHEN actual_delivery_date IS NULL THEN 1 ELSE 0 END) AS undelivered_shipments,
    ROUND(SUM(CASE WHEN actual_delivery_date IS NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS pending_pct
FROM shipment;

-- 2. Using Clauses (GROUP BY, HAVING, LIMIT)
SELECT 
    shipping_partner,
    shipment_priority,
    COUNT(*) AS pending_count,
    ROUND(SUM(shipping_cost), 2) AS pending_shipping_cost
FROM shipment
WHERE actual_delivery_date IS NULL
GROUP BY shipping_partner, shipment_priority
HAVING COUNT(*) > 50
ORDER BY pending_count DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW v_pending_by_partner AS
SELECT 
    shipping_partner,
    COUNT(*) AS pending_count,
    ROUND(AVG(shipping_cost), 2) AS avg_pending_cost
FROM shipment
WHERE actual_delivery_date IS NULL
GROUP BY shipping_partner;

SELECT d.shipping_partner, d.pending_count, d.avg_pending_cost
FROM (SELECT * FROM v_pending_by_partner) AS d
WHERE d.pending_count > (SELECT AVG(pending_count) FROM v_pending_by_partner)
ORDER BY d.pending_count DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_pending_shipments_report(IN min_pending INT)
BEGIN
    WITH pending_cte AS (
        SELECT 
            shipping_partner,
            shipment_priority,
            COUNT(*) AS pending_count
        FROM shipment
        WHERE actual_delivery_date IS NULL
        GROUP BY shipping_partner, shipment_priority
    )
    SELECT shipping_partner, shipment_priority, pending_count
    FROM pending_cte
    WHERE pending_count >= min_pending
    ORDER BY pending_count DESC;
END //
DELIMITER ;
CALL sp_pending_shipments_report(100);