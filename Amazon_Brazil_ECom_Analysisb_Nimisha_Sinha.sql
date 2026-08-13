-- Analysis 1
-- 1 Round the average payment values to integer (no decimal) for each payment type and display the results sorted in ascending order.

select payment_type, round(avg(payment_value)) as rounded_avg_payment from amazon_brazil.order_payment
group by payment_type
order by rounded_avg_payment asc

-- 2 Calculate the percentage of total orders for each payment type, rounded to one decimal place, and display them in descending order
SELECT  payment_type, ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS percentage_orders
FROM amazon_brazil.order_payment
GROUP BY payment_type
ORDER BY percentage_orders DESC
 
--  3 Identify all products priced between 100 and 500 BRL that contain the word 'Smart' in their nt_category_name)
SELECT ot.product_id, ot.price FROM amazon_brazil.order_items AS ot
JOIN amazon_brazil.products AS p
ON ot.product_id = p.product_id
WHERE ot.price >= 100 AND ot.price <= 500 
AND LOWER(p.product_category_name) LIKE '%smart%'
ORDER BY ot.price DESC;

-- 4 Determine the top 3 months with the highest total sales value, rounded to the nearest integer.
select extract (month from o.order_estimated_delivery_date) as months, round(sum (oi.price * oi.order_item_id)::NUMERIC, 0) as total_sales
from amazon_brazil.order_items as oi
join amazon_brazil.orders as o
on oi.order_id = o.order_id
group by months
order by total_sales desc
LIMIT 3;

-- 5 Find categories where the difference between the maximum and minimum product prices is greater than 500 BRL.
SELECT P.product_category_name, max(oi.price), min(oi.price), max(oi.price) - min(oi.price) as price_difference 
from amazon_brazil.products as p
join amazon_brazil.order_items as oi
on p.product_id = oi.product_id
group by p.product_category_name
having max(oi.price) - min(oi.price) >500
order by price_difference
-- 6 Identify the payment types with the least variance in transaction amounts, sorting by the smallest standard deviation first.
SELECT  payment_type, ROUND(STDDEV(payment_value), 2) AS std_deviation
FROM amazon_brazil.order_payment
GROUP BY payment_type
ORDER BY std_deviation ASC;
-- 7  Retrieve the list of products where the product category name is missing or contains only a single character.

select product_id, product_category_name from amazon_brazil.products
where product_category_name is null or length(product_category_name) = 1

--Analysis 2
-- 1 Segment order values into three ranges: orders less than 200 BRL, between 200 and 1000 BRL, and over 1000 BRL.
WITH order_values AS (
  SELECT 
    p.order_id,
    p.payment_type,
    SUM(oi.price) AS total_price
  FROM amazon_brazil.order_payment as p
  JOIN amazon_brazil.order_items oi 
    ON p.order_id = oi.order_id
  GROUP BY p.order_id, p.payment_type)
  SELECT  CASE 
    WHEN total_price < 200 THEN 'Low'
    WHEN total_price BETWEEN 200 AND 1000 THEN 'Medium'
    ELSE 'High'
  END AS order_value_segment,
  payment_type,
  COUNT(*) AS count
FROM order_values
GROUP BY order_value_segment, payment_type
ORDER BY count DESC;
-- 2 Calculate the minimum, maximum, and average price for each category, and list them in descending order by the average price.
Select
  p.product_category_name,
  MIN(oi.price) asmin_price,
  MAX(oi.price) as max_price,
  ROUND(AVG(oi.price), 2) as avg_price
from amazon_brazil.products as p
join amazon_brazil.order_items as oi 
  on p.product_id = oi.product_id
group by p.product_category_name
Order by avg_price desc
-- 3  Find all customers with more than one order, and display their customer unique IDs along with the total number of orders they have placed
select c.customer_unique_id, count(o.order_id) as total_orders
from amazon_brazil.customers as c
join amazon_brazil.orders as o
on c.customer_id = o.customer_id
group by c.customer_unique_id
having count(o.order_id) > 1
order by total_orders desc
-- 4 Use a temporary table to define these categories and join it with the customers table  
WITH customer_order_count AS (
SELECT c.customer_unique_id,
COUNT(o.order_id) AS order_qty
FROM amazon_brazil.orders AS o
JOIN amazon_brazil.customers AS c
ON c.customer_id = o.customer_id
GROUP BY c.customer_unique_id
)

SELECT customer_unique_id,
CASE
WHEN order_qty = 1 THEN 'New'
WHEN order_qty BETWEEN 2 AND 4 THEN 'Returning'
ELSE 'Loyal'
END AS customer_type
FROM customer_order_count
ORDER BY customer_type;
-- 5 Use joins between the tables to calculate the total revenue for each product category. Display the top 5 categories.
select P.product_category_name, round(sum(oi.price), 2) as total_revenue
from amazon_brazil.products as p 
join amazon_brazil.order_items as oi
on p.product_id = oi.product_id
group by p.product_category_name
order by total_revenue desc
limit 5

--Analysis 3
-- 1 ompare the total sales between different seasons 
SELECT 
 season, ROUND(SUM(TOTAL_SALES), 2) AS total_sales
FROM (
SELECT 
CASE
WHEN EXTRACT(MONTH FROM o.order_purchase_timestamp) IN (3, 4, 5) THEN 'Spring'
WHEN EXTRACT(MONTH FROM o.order_purchase_timestamp) IN (6, 7, 8) THEN 'Summer'
WHEN EXTRACT(MONTH FROM o.order_purchase_timestamp) IN (9, 10, 11) THEN 'Autumn'
ELSE 'Winter'
END AS season,
oi.price AS total_sales
FROM amazon_brazil.orders AS o
JOIN amazon_brazil.order_items AS oi 
ON o.order_id = oi.order_id
) AS seasonal_sales
GROUP BY season
ORDER BY total_sales DESC
-- 2 The inventory team is interested in identifying products that have sales volumes above the overall average
SELECT product_id, SUM(order_item_id) AS total_quantity_sold
FROM amazon_brazil.order_items
GROUP BY product_id
HAVING SUM(order_item_id) > (
SELECT 
AVG(product_quantity) 
FROM (
SELECT 
product_id,
SUM(order_item_id) AS product_quantity
FROM amazon_brazil.order_items 
GROUP BY product_id
        ) AS avg_table
    )
ORDER BY total_quantity_sold DESC;
-- 3 Analysing the monthly trends
SELECT 
EXTRACT(MONTH FROM o.order_purchase_timestamp) AS month,
ROUND(SUM(oi.price)) AS total_revenue
FROM amazon_brazil.orders o
JOIN amazon_brazil.order_items oi
ON o.order_id = oi.order_id
WHERE EXTRACT(YEAR FROM o.order_purchase_timestamp) = 2018
GROUP BY 
    month
ORDER By total_revenue DESC;
-- 4 crete a customer  segmentation based on purchase frequency 
WITH customer_order_counts AS (
SELECT  c.customer_unique_id, COUNT(o.order_id) AS order_count
FROM amazon_brazil.customers c
JOIN amazon_brazil.orders o 
ON c.customer_id = o.customer_id
GROUP BY c.customer_unique_id
)
SELECT customer_unique_id,
CASE 
WHEN order_count BETWEEN 1 AND 2 THEN 'Occasional'
WHEN order_count BETWEEN 3 AND 5 THEN 'Regular'
WHEN order_count > 5 THEN 'Loyal'
END AS customer_segment
FROM customer_order_counts
ORDER BY customer_segment
-- 5 Rank customers based on avg_order_value
WITH customer_avg_order_value AS (
SELECT o.customer_id,
ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM amazon_brazil.orders o
JOIN amazon_brazil.order_items oi
ON o.order_id = oi.order_id
GROUP BY o.customer_id
)

SELECT customer_id, avg_order_value,
RANK() OVER (ORDER BY avg_order_value DESC) AS customer_rank
FROM customer_avg_order_value
ORDER BY customer_rank
LIMIT 20;
-- 6 Calculate monthly cumulative sales for each product from the date of its first sale
WITH RECURSIVE recursive_sales AS (
-- Base case
SELECT
product_id,
DATE_TRUNC('month', o.order_purchase_timestamp) AS sale_month,
SUM(oi.price) AS total_sales
FROM amazon_brazil.order_items oi
JOIN amazon_brazil.orders o ON oi.order_id = o.order_id
GROUP BY product_id, sale_month

UNION ALL

  -- Recursive part (usually to build month-on-month cumulative values)
  SELECT
    rs.product_id,
    rs_next.sale_month,
    rs.total_sales + rs_next.total_sales
  FROM recursive_sales rs
  JOIN (
    SELECT
      product_id,
      DATE_TRUNC('month', o.order_purchase_timestamp) AS sale_month,
      SUM(oi.price) AS total_sales
    FROM amazon_brazil.order_items oi
    JOIN amazon_brazil.orders o ON oi.order_id = o.order_id
    GROUP BY product_id, sale_month
  ) rs_next
  ON rs.product_id = rs_next.product_id AND rs.sale_month < rs_next.sale_month
)
SELECT * FROM recursive_sales
ORDER BY product_id, sale_month;
-- 7 To understand how different payment methods affect monthly sales growth
WITH monthly_sales AS (
    SELECT 
        p.payment_type,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS sale_month,
        ROUND(SUM(oi.price), 2) AS monthly_total
    FROM amazon_brazil.orders o
    JOIN amazon_brazil.order_items oi ON o.order_id = oi.order_id
    JOIN amazon_brazil.order_payment p ON o.order_id = p.order_id
 WHERE EXTRACT(YEAR FROM o.order_purchase_timestamp) = 2018
    GROUP BY p.payment_type, sale_month
),

monthly_growth AS (
    SELECT 
        payment_type,
        sale_month,
        monthly_total,
        ROUND(
            (monthly_total - LAG(monthly_total) OVER (PARTITION BY payment_type ORDER BY sale_month)) 
            / NULLIF(LAG(monthly_total) OVER (PARTITION BY payment_type ORDER BY sale_month), 0) 
            * 100, 
        2) AS monthly_change
    FROM monthly_sales
)

SELECT * 
FROM monthly_growth
ORDER BY payment_type, sale_month;

