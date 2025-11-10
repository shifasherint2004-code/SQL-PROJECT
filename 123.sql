CREATE TABLE amazon_sales (
    order_id VARCHAR(20) PRIMARY KEY,
    order_date DATE,
    customer_id VARCHAR(20),
    product_category VARCHAR(50),
    product_name VARCHAR(100),
    quantity INT,
    unit_price NUMERIC(10,2),
    total_sales NUMERIC(12,2),
    payment_method VARCHAR(50),
    delivery_status VARCHAR(20),
    review_rating INT
);

CREATE TABLE orders (
    order_id VARCHAR(20) PRIMARY KEY,
    order_date DATE,
    customer_id VARCHAR(20),
    payment_method VARCHAR(50),
    delivery_status VARCHAR(20),
    review_rating INT
);

INSERT INTO orders (order_id, order_date,
customer_id, payment_method,
delivery_status, review_rating)
SELECT 
    order_id,
    order_date,
    customer_id,
    payment_method,
    delivery_status,
    review_rating
FROM amazon_sales;

CREATE TABLE product_details (
    order_id VARCHAR(20),
    product_category VARCHAR(50),
    product_name VARCHAR(100),
    quantity INT,
    unit_price NUMERIC(10,2),
    total_sales NUMERIC(12,2),
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
INSERT INTO product_details (order_id,
product_category, product_name, 
quantity, unit_price, total_sales)
SELECT
    order_id,
    product_category,
    product_name,
    quantity,
    unit_price,
    total_sales
FROM amazon_sales;
-- 1)Find the Total revenue by product category
SELECT product_category,
ROUND(SUM(total_sales)) as category_revenue
FROM product_details
GROUP BY product_category
ORDER BY category_revenue DESC;

-- 2) products whose total sales are above the average product sales.


SELECT order_id,product_name,
ROUND(SUM(total_sales)) as TOTAL
FROM product_details
GROUP BY order_id,product_name
HAVING SUM(total_sales)>
(SELECT AVG(total_sales)
FROM product_details)
LIMIT 5;



-- 3) Peak & Low Months
WITH monthly_sales AS(
   SELECT 
   TO_CHAR(o.order_date,'month') AS month,
   ROUND(SUM(p.total_sales)) AS month_total
   FROM orders o 
   JOIN product_details p
   ON o.order_id=p.order_id
   GROUP BY TO_CHAR(o.order_date,'month'),EXTRACT ('month' FROM o.order_date )
   ORDER BY EXTRACT ('month' FROM o.order_date )
)
SELECT 
    month,month_total,
	CASE 
	  WHEN month_total > 9000000 THEN 'Peak Range'
      WHEN month_total BETWEEN 8000000 AND 9000000 THEN 'Above Average'
      WHEN month_total BETWEEN 7000000 AND 8000000 THEN 'Average'
      ELSE 'Low Range'
    END AS month_status
FROM monthly_sales
ORDER BY month_total DESC;

-- 4) products whose total quantity sold is higher than the overall average quantity 
-- sold across all products.

WITH product_total AS (
SELECT product_name,SUM(quantity) AS tot_quantity 
FROM product_details
GROUP BY product_name
) ,
avg_quantity AS(SELECT AVG(tot_quantity)AS avg_tot_q FROM product_total)
SELECT *
 FROM product_total

WHERE tot_quantity>
(SELECT avg_tot_q FROM avg_quantity)
order by tot_quantity desc;

-- 5)product categories whose revenue is above the average category revenue

WITH product_revenue AS (
   SELECT product_name,
   ROUND(SUM(total_sales)) AS product_total
   FROM product_details
   GROUP BY product_name
),
avg_cat AS (
   SELECT AVG(product_total)
   AS avg_product_sales
   FROM product_revenue
)
SELECT * FROM product_revenue
WHERE product_total>(SELECT avg_product_sales 
FROM  avg_cat);



-- 6)Interpretation of customer feedback.

SELECT o.customer_id,p.product_name,
CASE 
   WHEN O.review_rating =5 THEN 'excellent product'
   WHEN O.review_rating =4 THEN 'satisfied with the product'
   WHEN O.review_rating =3 THEN 'fair deal'
   WHEN O.review_rating =2 THEN 'poor packaging'
   ELSE  'waste of money'
END AS review
FROM orders o
JOIN product_details p
ON o.order_id= p.order_id;



-- 7) TOP 5 PRODUCTS
SELECT product_name,ROUND( SUM(total_sales)) AS tot_product,
RANK()OVER (ORDER BY SUM (total_sales) DESC) AS rank
FROM product_details

GROUP BY product_name
LIMIT 5;






-- 8)Which product category have the highest delayed deliveries

SELECT p.product_category,COUNT(*)AS pending_orders
 FROM orders o
 JOIN product_details p
 ON o.order_id=p.order_id
 WHERE  o.delivery_status='Pending'
GROUP BY p.product_category,o.delivery_status
ORDER BY pending_orders desc;

-- 9)Compare customer spending month-to-month

WITH customer_month AS (
SELECT 
 TO_CHAR(o.order_date,'MONTH') AS Months,
 ROUND(SUM(p.total_sales)) AS monthly_total
 FROM orders o
 JOIN product_details p
 ON o.order_id=p.order_id
 GROUP BY Months,EXTRACT ('MONTH' FROM o.order_date)
 ORDER BY EXTRACT ('MONTH' FROM o.order_date)
 
 )
SELECT 
 Months,monthly_total,
 LAG(monthly_total)OVER()AS prev_month_total,
 monthly_total-LAG(monthly_total) OVER ()AS defference_from_prev,
CASE  
   WHEN monthly_total-LAG(monthly_total) OVER ()>0 THEN 'sales increased'
   WHEN monthly_total-LAG(monthly_total) OVER ()<=0 THEN 'sales decreased'
   ELSE '[null]'
END AS sales_trend
FROM customer_month;

-- 10)Find the most preferred payment method

SELECT payment_method,
COUNT(payment_method)AS total_orders
FROM orders
GROUP BY payment_method
ORDER BY total_orders DESC;









