-- 	Creating Dtabase
CREATE DATABASE Segmentation;
USE Segmentation;

-- Creating Tables and Importing Data
CREATE TABLE Products(
  Product_id INT PRIMARY KEY,
  Product_name TEXT,
  Category TEXT,
  Brand TEXT,
  Unit_Price DOUBLE
);

CREATE TABLE Customers(
  Customer_id INT PRIMARY KEY,
  Customer_name TEXT,
  Email TEXT,
  Address TEXT,
  District TEXT,
  Pin_code INT,
  Registration_date DATE
);

CREATE TABLE Orders(
  Order_id INT ,
  Customer_id INT,
  Product_id INT,
  Order_date DATE,
  Quantity INT,
  Total_Amount Double,
  FOREIGN KEY (Customer_id) REFERENCES Customers(Customer_id),
  FOREIGN KEY (Product_id) REFERENCES Products(Product_id)
);

-- Checking Imported Data
SELECT * FROM Orders;
SELECT COUNT(*) FROM Orders;
SELECT * FROM Customers;
SELECT COUNT(*) FROM Customers;
SELECT * FROM Products;
SELECT COUNT(*) FROM Products;

-- Data Cleaning
-- Any customer id from orders Which does not exist in Customers table
SELECT Customer_id FROM Orders 
WHERE Customer_id NOT IN(SELECT Customer_id FROM Customers);

-- Any Return transaction checking
SELECT Order_id FROM Orders
WHERE Quantity <=0;

-- Any calcellation transaction checking
SELECT Order_id FROM Orders
WHERE Order_id LIKE "C%";

-- Checking product with 0 or less unit prize
SELECT * FROM Products
WHERE Unit_Price <=0;


-- Calculating total order values
WITH retail_sales AS (
  SELECT
     Customer_id,
     Order_date,
     (O.Quantity * P.Unit_Price) AS Order_Amount
  FROM Orders AS O
  JOIN Products AS P ON O.Product_id = P.Product_id
),
-- Calculating Recency, Frequency, Monetary
rfm_base AS (
  SELECT 
      Customer_id,
      DATEDIFF(DATE('2025-01-01'),MAX(Order_date)) AS Recency,
      COUNT(DISTINCT Order_date) AS Frequency,
      ROUND(SUM(Order_Amount),2) AS Monetary
  FROM retail_sales
  GROUP BY Customer_id
),
-- Giving RFM Score
rfm_score AS (
  SELECT
     Customer_id,
     Recency,
     Frequency,
     Monetary,
     NTILE(4) OVER (ORDER BY Recency DESC) AS R_Score,
     NTILE(4) OVER (ORDER BY Frequency ASC) AS F_Score,
     NTILE(4) OVER (ORDER BY Monetary ASC) AS M_Score
  FROM rfm_base
),
-- Dividing into segments
Segments AS (
  SELECT
     Customer_id,
     Recency,
     Frequency,
     Monetary,
     R_Score,
     F_Score,
     M_Score,
     CASE
         WHEN R_Score = 4 AND F_Score = 4 AND M_Score = 4 THEN "Champions"
         WHEN R_Score IN (3,4) AND F_Score IN (3,4)  THEN "Loyal Customers"
         WHEN R_Score >=3  AND F_Score IN (2,3)  THEN "Potential Loyalists"
         WHEN R_Score = 4 AND F_Score = 1  THEN "New Customers"
         WHEN R_Score = 3 AND F_Score = 1  THEN "Promising"
         WHEN R_Score <=2 AND F_Score >=3  THEN "At Risk"
         WHEN R_Score <=2 AND F_Score <=2  THEN "Hibernating"
	     ELSE "Other"
     END AS Customer_Segments
  FROM rfm_score
) 
-- Final Result
 SELECT
    S.Customer_id,
    C.Customer_Name,
    C.District,
    S.Recency,
    S.Frequency,
    S.Monetary,
    S.Customer_Segments
 FROM Segments AS S
 JOIN Customers AS C
 ON S.customer_id = C.Customer_id;