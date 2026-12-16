# end-to-end-supply-chain-sql-project
End-to-end supply chain analytics using MySQL across 10 relational tables (115,510 rows) covering orders, products, warehouses, inventory, shipments, and risk events, with joins, views, CTEs, subqueries, and stored procedures.
# End-to-End Supply Chain Analysis Using MySQL

## Overview
This project analyzes end-to-end retail supply chain operations in **MySQL Workbench** across **10 relational tables** (`115,510` total rows)[cite: 1]. It covers product categories, warehouses, suppliers, customers, orders, order line items, warehouse inventory, shipments, and supply chain risk events to uncover revenue drivers, inventory bottlenecks, carrier delivery performance, and financial risk exposure[cite: 1].

---

## Dataset & Schema (`supply_chain_db`)
| Table Name | Rows | Primary Key | Key Columns |
| :--- | :---: | :--- | :--- |
| `categories` | 20 | `category_id` | `category_name`, `description`, `status` |
| `warehouses` | 25 | `warehouse_id` | `warehouse_name`, `city`, `state`, `storage_capacity`, `status` |
| `suppliers` | 500 | `supplier_id` | `supplier_name`, `country`, `supplier_rating`, `lead_time_days`, `status` |
| `customers` | 5,000 | `customer_id` | `first_name`, `last_name`, `city`, `state`, `customer_segment`, `loyalty_level` |
| `products` | 5,000 | `product_id` | `product_name`, `category_id`, `supplier_id`, `brand`, `cost_price`, `selling_price`, `reorder_level` |
| `orders` | 15,000 | `order_id` | `customer_id`, `order_date`, `order_status`, `payment_method`, `payment_status`, `final_amount` |
| `order_items` | 44,965 | `order_item_id` | `order_id`, `product_id`, `quantity`, `unit_price`, `discount_amount`, `line_total` |
| `inventory` | 25,000 | `inventory_id` | `product_id`, `warehouse_id`, `available_stock`, `reorder_level`, `reserved_stock`, `damaged_stock` |
| `shipment` | 15,000 | `shipment_id` | `order_id`, `warehouse_id`, `shipping_partner`, `actual_delivery_date`, `delivery_days`, `shipping_cost` |
| `risk_events` | 5,000 | `risk_event_id` | `shipment_id`, `warehouse_id`, `supplier_id`, `product_id`, `risk_category`, `risk_type`, `severity`, `estimated_loss`[cite: 1] |

---

## Key Relationships & Constraints (13 Foreign Keys)
* `categories` $\rightarrow$ `products` (`1:N`) via `category_id`
* `suppliers` $\rightarrow$ `products` (`1:N`) via `supplier_id`
* `customers` $\rightarrow$ `orders` (`1:N`) via `customer_id`
* `orders` $\rightarrow$ `order_items` (`1:N`) via `order_id`
* `products` $\rightarrow$ `order_items` (`1:N`) via `product_id`
* `products` $\rightarrow$ `inventory` (`1:N`) via `product_id`
* `warehouses` $\rightarrow$ `inventory` (`1:N`) via `warehouse_id`
* `orders` $\rightarrow$ `shipment` (`1:N`) via `order_id`
* `warehouses` $\rightarrow$ `shipment` (`1:N`) via `warehouse_id`
* `shipment` $\rightarrow$ `risk_events` (`1:N`) via `shipment_id`
* `warehouses` $\rightarrow$ `risk_events` (`1:N`) via `warehouse_id`
* `suppliers` $\rightarrow$ `risk_events` (`1:N`) via `supplier_id`
* `products` $\rightarrow$ `risk_events` (`1:N`) via `product_id`[cite: 1]

---

## SQL Concepts & Techniques Used
* **DDL & Data Import:** `CREATE DATABASE`, `CREATE TABLE`, `ALTER TABLE`, `PRIMARY KEY`, `FOREIGN KEY`, `STR_TO_DATE`, and `LOAD DATA LOCAL INFILE`
* **DQL & Aggregations:** `SELECT`, `WHERE`, `GROUP BY`, `HAVING`, `ORDER BY`, `LIMIT`, `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`, `ROUND`, `CASE WHEN`
* **Joins & Subqueries:** `INNER JOIN`, `LEFT JOIN`, scalar subqueries, derived tables, and correlated subqueries
* **Advanced SQL:** Common Table Expressions (`CTE`), `VIEW`, `STORED PROCEDURE`, and window functions (`DENSE_RANK`)

---

## Key Insights Found
* **Revenue & Payment Leaders:** Across `15,000` orders, total revenue reached **₹78,59,17,871.52** (average order value **₹52,394.52**). **Electronics** leads category revenue at **₹8,76,85,100.87**, while **UPI** ranks #1 among paid payment methods with **₹26,85,47,354.91** across `5,107` orders.
* **Inventory Replenishment Gaps:** **1,797** out of `25,000` inventory records (`7.19%`) are at or below their `reorder_level`, led by **Patna Warehouse** (`95` low-stock items) and **Bhopal Warehouse** (`90`).
* **Shipping & Backlog Analysis:** Delivered shipments average **5.1 days** overall, with **India Post** and **Shadowfax** averaging **5.01 days** and **XpressBees** offering the lowest average shipping cost (**₹511.26**). However, **3,972** shipments (`26.48%`) remain undelivered, with **Delhivery** (`1,178`), **Blue Dart** (`807`), and **DTDC** (`605`) holding the largest backlogs.
* **Risk & Mismatch Findings:** Total estimated loss across `5,000` risk events is **₹16,89,24,045**, with **Critical Logistics** events alone accounting for **₹2,58,25,032**. Additionally, **5,787** of `15,000` orders show an order-versus-shipment status mismatch, and **4,497** risk events show a mismatch between `risk_category` and `impact_area`.

---

## Sample Analytical Queries

### 1. Simple Query — Total Orders & Revenue
```sql
SELECT 
    COUNT(*) AS total_orders,
    ROUND(SUM(final_amount), 2) AS total_revenue,
    ROUND(AVG(final_amount), 2) AS avg_order_value
FROM orders;


## 2. Join + Group By — Top 5 Categories by Revenue
SQL
SELECT 
    c.category_name,
    COUNT(DISTINCT p.product_id) AS product_count,
    SUM(oi.quantity) AS units_sold,
    ROUND(SUM(oi.line_total), 2) AS total_revenue
FROM categories c
JOIN products p ON c.category_id = p.category_id
JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY c.category_id, c.category_name
ORDER BY total_revenue DESC
LIMIT 5;
## 3. View + Derived Table + Subquery — Partners Above Average in Pending Shipments
SQL
CREATE OR REPLACE VIEW v_pending_by_partner AS
SELECT shipping_partner, COUNT(*) AS pending_count
FROM shipment
WHERE actual_delivery_date IS NULL
GROUP BY shipping_partner;

SELECT d.shipping_partner, d.pending_count
FROM (SELECT * FROM v_pending_by_partner) AS d
WHERE d.pending_count > (SELECT AVG(pending_count) FROM v_pending_by_partner)
ORDER BY d.pending_count DESC;
## 4. Stored Procedure + CTE — Top Customers by Loyalty Tier
SQL
DELIMITER //
CREATE PROCEDURE sp_top_customers_by_loyalty(IN loy_level VARCHAR(30))
BEGIN
    WITH buyer_cte AS (
        SELECT 
            c.customer_id,
            CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
            COUNT(o.order_id) AS total_orders,
            ROUND(SUM(o.final_amount), 2) AS total_spent
        FROM customers c
        JOIN orders o ON c.customer_id = o.customer_id
        WHERE c.loyalty_level = loy_level
        GROUP BY c.customer_id, c.first_name, c.last_name
    )
    SELECT customer_id, customer_name, total_orders, total_spent
    FROM buyer_cte
    ORDER BY total_spent DESC
    LIMIT 5;
END //
DELIMITER ;

CALL sp_top_customers_by_loyalty('Gold');

