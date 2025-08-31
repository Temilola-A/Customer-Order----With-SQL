CREATE DATABASE business_sales;
USE business_sales;

SELECT * FROM business_customer;
SELECT * FROM business_order;

-- Calculate the total revenue for the entire dataset and by region
 
-- Total revenue overall
SELECT SUM(Revenue) AS total_revenue
FROM business_order;
-- Total revenue by Region
SELECT Region, SUM(Revenue) AS TotalRevenue
FROM business_order
GROUP BY Region
ORDER BY TotalRevenue DESC;

-- Find the top 5 customers by total revenue and show their name, state, and total orders.

SELECT bc.CustomerID, bc.customername, COUNT(bo.OrderID) AS Totalorder, bc.state, SUM(bo.Revenue) AS Totalrevenue  
FROM business_customer AS bc
LEFT JOIN business_order AS bo 
ON bc.customerID = bo.customerID
GROUP BY bc.CustomerID, bc.customername, bc.state
ORDER BY Totalrevenue DESC
LIMIT 5;

--  Identify the top 3 best-selling products by total revenue and quantity sold.

SELECT Product, SUM(Quantity)AS Quantitysold, SUM(Revenue)AS Totalrevenue
FROM business_order
GROUP BY Product
ORDER BY Totalrevenue DESC
LIMIT 3;
-- Top 3 products by Combined 
WITH RankedProducts AS (
    SELECT Product, 
           SUM(Quantity) AS QuantitySold, 
           SUM(Revenue) AS TotalRevenue,
           RANK() OVER (ORDER BY SUM(Revenue) DESC) AS RevenueRank,
           RANK() OVER (ORDER BY SUM(Quantity) DESC) AS QuantityRank
    FROM business_order
    GROUP BY Product
)
SELECT Product, QuantitySold, TotalRevenue, RevenueRank, QuantityRank,
       (RevenueRank + QuantityRank) AS CombinedScore
FROM RankedProducts
ORDER BY (RevenueRank + QuantityRank) ASC
LIMIT 3;

-- Classify customers into High-value, Medium-value, and Low-value segments based on their total spending.
SELECT * FROM business_customer;
SELECT * FROM business_order;

WITH customer_revenue AS (
    SELECT c.Customerid,
           SUM(o.Revenue) AS total_spent
    FROM Business_Customer c
    JOIN Business_Order o ON c.Customerid = o.Customerid
    GROUP BY c.Customerid
)
SELECT Customerid,
       CASE 
         WHEN total_spent > 1000 THEN 'High-Value'
         WHEN total_spent BETWEEN 500 AND 1000 THEN 'Medium-Value'
         ELSE 'Low-Value'
       END AS segment
FROM customer_revenue;

-- Calculate the month-over-month sales growth rate for the last 6 months.
WITH monthly_sales AS (
    SELECT DATE_FORMAT(Orderdate, '%Y-%m') AS month,
           SUM(Revenue) AS revenue
    FROM Business_Order
    GROUP BY DATE_FORMAT(Orderdate, '%Y-%m')
)
SELECT month,
       revenue,
       LAG(revenue) OVER (ORDER BY month) AS prev_revenue,
       ROUND(((revenue - LAG(revenue) OVER (ORDER BY month)) 
              / LAG(revenue) OVER (ORDER BY month)) * 100, 2) AS growth_rate
FROM monthly_sales;


-- Find customers who made purchases in consecutive months.
WITH monthly_customers AS (
    SELECT DISTINCT Customerid,
           DATE_FORMAT(Orderdate, '%Y-%m') AS month
    FROM Business_Order
)
SELECT Customerid, month
FROM (
    SELECT Customerid, month,
           LAG(month) OVER (PARTITION BY Customerid ORDER BY month) AS prev_month
    FROM monthly_customers
) t
WHERE TIMESTAMPDIFF(MONTH, prev_month, month) = 1;


-- Find the percentage of total revenue contributed by the top 10% of customers.
WITH customer_spending AS (
    SELECT c.Customerid,
           SUM(o.Revenue) AS total_spent
    FROM Business_Customer c
    JOIN Business_Order o ON c.Customerid = o.Customerid
    GROUP BY c.Customerid
),
ranked AS (
    SELECT Customerid, total_spent,
           NTILE(10) OVER (ORDER BY total_spent DESC) AS decile
    FROM customer_spending
)
SELECT SUM(total_spent) / (SELECT SUM(total_spent) FROM customer_spending) * 100 AS contribution_percentage
FROM ranked
WHERE decile = 1;


-- Calculate the average order value grouped by payment type.
SELECT Paymenttype,
       AVG(Revenue) AS avg_order_value
FROM Business_Order
GROUP BY Paymenttype;


-- For each customer, retrieve their first purchase date and most recent purchase date.
SELECT c.Customerid,
       MIN(o.Orderdate) AS first_purchase,
       MAX(o.Orderdate) AS last_purchase
FROM Business_Customer c
JOIN Business_Order o ON c.Customerid = o.Customerid
GROUP BY c.Customerid;


-- Show revenue by product category for each month using a CTE.
WITH category_revenue AS (
    SELECT DATE_FORMAT(Orderdate, '%Y-%m') AS month,
           Category,
           SUM(Revenue) AS revenue
    FROM Business_Order
    GROUP BY month, Category
)
SELECT * FROM category_revenue ORDER BY month;


-- Identify all customers who registered but never placed an order.
SELECT c.Customerid, c.Customername
FROM Business_Customer c
LEFT JOIN Business_Order o ON c.Customerid = o.Customerid
WHERE o.Orderid IS NULL;


-- Create a running total of revenue ordered by transaction date.
SELECT Orderdate,
       SUM(Revenue) AS daily_revenue,
       SUM(SUM(Revenue)) OVER (ORDER BY Orderdate) AS running_total
FROM Business_Order
GROUP BY Orderdate;


-- Retrieve the top 5 states generating the highest revenue, along with their revenue share.
SELECT c.State,
       SUM(o.Revenue) AS total_revenue
FROM Business_Customer c
JOIN Business_Order o ON c.Customerid = o.Customerid
GROUP BY c.State
ORDER BY total_revenue DESC
LIMIT 5;


-- For each region, find the product with the highest sales.
WITH product_sales AS (
    SELECT Region, Product,
           SUM(Quantity) AS total_sold,
           ROW_NUMBER() OVER (PARTITION BY Region ORDER BY SUM(Quantity) DESC) AS rn
    FROM Business_Order
    GROUP BY Region, Product
)
SELECT Region, Product, total_sold
FROM product_sales
WHERE rn = 1;


-- Using CASE statements, group customers into age brackets (e.g., 18–25, 26–35, 36–50, 50+) and calculate revenue contribution.

SELECT Agegroup,
       SUM(o.Revenue) AS revenue
FROM Business_Customer c
JOIN Business_Order o ON c.Customerid = o.Customerid
GROUP BY Agegroup;


-- Identify all orders that were cancelled or refunded and calculate the total lost revenue.
SELECT SUM(Revenue) AS lost_revenue
FROM Business_Order
WHERE category = 'Refunded' OR category = 'Cancelled';


-- Calculate the total revenue per customer and rank them by value using window functions.
SELECT c.Customerid,
       SUM(o.Revenue) AS lifetime_value,
       RANK() OVER (ORDER BY SUM(o.Revenue) DESC) AS rank_value
FROM Business_Customer c
JOIN Business_Order o ON c.Customerid = o.Customerid
GROUP BY c.Customerid;


-- Find the number of customers who placed more than one order in the same month.
SELECT Customerid,
       COUNT(Orderid) AS orders_in_month,
       DATE_FORMAT(Orderdate, '%Y-%m') AS month
FROM Business_Order
GROUP BY Customerid, month
HAVING COUNT(Orderid) > 1;


-- Calculate the difference in total revenue between the highest-grossing category and the lowest-grossing category.
WITH category_sales AS (
    SELECT Category, SUM(Revenue) AS revenue
    FROM Business_Order
    GROUP BY Category
)
SELECT MAX(revenue) - MIN(revenue) AS revenue_gap


-- Find all orders where the order value was greater than the overall average order value.
WITH order_values AS (
    SELECT Orderid,
           SUM(Revenue) AS order_value
    FROM Business_Order
    GROUP BY Orderid
)
SELECT *
FROM order_values
WHERE order_value > (SELECT AVG(order_value) FROM order_values);


-- Find customers who haven’t purchased anything in the last 6 months.
SELECT c.Customerid, c.Customername
FROM Business_Customer c
WHERE NOT EXISTS (
    SELECT 1 FROM Business_Order o
    WHERE o.Customerid = c.Customerid
      AND o.Orderdate >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
);

-- Compare total revenue across different shipping methods.
SELECT Shipname,
       SUM(Revenue) AS total_revenue
FROM Business_Order
GROUP BY Shipname;






