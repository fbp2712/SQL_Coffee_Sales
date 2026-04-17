-- DATA CLEANING --
SELECT * FROM coffee_sales;

DESCRIBE coffee_sales;

CREATE TABLE coffee
LIKE coffee_sales;

INSERT INTO coffee 
SELECT * FROM coffee_sales;
DESCRIBE coffee;
SELECT * FROM coffee;
-- Rename Column --
ALTER TABLE coffee
RENAME COLUMN ï»¿transaction_id TO transaction_id;
-- Change Data Type transaction_id --
ALTER TABLE coffee
MODIFY COLUMN transaction_id text;
-- Change Data Type transaction_date --
UPDATE coffee 
SET transaction_date = STR_TO_DATE(transaction_date, '%d/%m/%Y');
ALTER TABLE coffee
MODIFY COLUMN transaction_date DATE;
-- Change Data Type transaction_time --
ALTER TABLE coffee 
MODIFY COLUMN transaction_time TIME;
-- Change Data Type store_id --
ALTER TABLE coffee
MODIFY COLUMN store_id text;
-- 
-- Hapus simbol $ terlebih dahulu
UPDATE coffee 
SET Revenue = REPLACE(Revenue, '$', '');
-- Ubah tipe data ke DECIMAL (lebih cocok untuk uang daripada INT)
ALTER TABLE coffee 
MODIFY COLUMN Revenue DECIMAL(10,2);
SELECT * FROM coffee;
-- Null Check --
SELECT 
    SUM(CASE WHEN transaction_id IS NULL THEN 1 ELSE 0 END) AS null_id,
    SUM(CASE WHEN transaction_date IS NULL THEN 1 ELSE 0 END) AS null_date,
    SUM(CASE WHEN transaction_time IS NULL THEN 1 ELSE 0 END) AS null_time,
    SUM(CASE WHEN Revenue IS NULL THEN 1 ELSE 0 END) AS null_revenue,
    SUM(CASE WHEN store_id IS NULL THEN 1 ELSE 0 END) AS null_store_id,
    SUM(CASE WHEN store_location IS NULL THEN 1 ELSE 0 END) AS null_store_location,
    SUM(CASE WHEN product_id IS NULL THEN 1 ELSE 0 END) AS null_product_id,
    SUM(CASE WHEN unit_price IS NULL THEN 1 ELSE 0 END) AS null_price,
    SUM(CASE WHEN product_category IS NULL THEN 1 ELSE 0 END) AS null_product_category,
    SUM(CASE WHEN product_type IS NULL THEN 1 ELSE 0 END) AS null_product_type,
    SUM(CASE WHEN product_detail IS NULL THEN 1 ELSE 0 END) AS null_product_detail,
    SUM(CASE WHEN Month IS NULL THEN 1 ELSE 0 END) AS null_Month
FROM coffee;

-- DATA ANALYSIS --
-- Exploratory Data Analysis (fix)-- 
SELECT Product_category, 
		COUNT(transaction_id) Total_Transactions, 
		SUM(revenue) Revenues 
FROM Coffee
GROUP BY 1
ORDER BY 2 DESC, 3 DESC;

-- Product Category & Number of Product Detail (fix)--
SELECT Product_Category, 
COUNT(DISTINCT product_detail) AS Number_of_Product_detail
FROM coffee GROUP BY product_category ORDER BY 2 DESC;

-- Store Location, Total Transactions, and Total Revenue (fix) -- 
SELECT store_location, 
		COUNT(transaction_id) AS Total_Transactions, 
        SUM(revenue) AS Total_Revenue
FROM coffee
GROUP BY 1 
ORDER BY 2 DESC,3 DESC;

-- Transaction Time (fix)--
SELECT HOUR(transaction_time) AS Operational_Time,
		COUNT(transaction_id) Total_Transactions, 
		SUM(revenue) Revenues
FROM coffee 
GROUP BY 1
ORDER BY 1 ASC;

-- General Information -- 
WITH step1 AS(SELECT MONTH(transaction_date) AS Month_,
		COUNT(transaction_id) AS monthly_total_transactions, 
        SUM(revenue) Monthly_Total_Revenue 
FROM coffee
GROUP BY 1
ORDER BY 1 ASC
) SELECT *, SUM(monthly_total_transactions) OVER() AS Total_Transactions,
		SUM(Monthly_Total_Revenue) OVER () AS Total_Revenue
FROM step1;

-- Q2 Transactions & Revenue per Month (fix)-- 
WITH step1 AS(SELECT
       MONTH(transaction_date) AS Month_,
       COUNT(transaction_id) Transactions,
       SUM(revenue) Revenue
FROM coffee
WHERE MONTH(transaction_date) IN (4,5,6)
GROUP BY 1
ORDER BY 1 ASC
), step2 AS(
SELECT *, sum(transactions) OVER() Total_Transactions,
	  SUM(revenue) OVER() Revenues,
	   COALESCE(LAG(transactions) OVER(ORDER BY Month_), transactions) AS prev_trx,
	   COALESCE(LAG(revenue) OVER(ORDER BY Month_), revenue) AS prev_revenue
FROM step1
) 
SELECT Month_, Transactions, Revenue, 
	    ((transactions-prev_trx)/prev_trx)*100 AS trx_growth,
         ((revenue-prev_revenue)/prev_revenue)*100 AS revenue_growth,
         total_transactions, Revenues
FROM step2;

-- Q2 transactions & revenue per product category (Fix)--
WITH step1 AS(SELECT
       product_category,
       COUNT(transaction_id) Transactions,
       SUM(revenue) Revenue
FROM coffee
WHERE MONTH(transaction_date) IN (4,5,6)
GROUP BY 1
ORDER BY 2 DESC, 3 DESC
) 
SELECT *, sum(transactions) OVER() Total_Transactions,
	  SUM(revenue) OVER() Revenues,
      ROW_NUMBER() OVER(ORDER BY Revenue DESC) ranked
FROM step1;

-- Pareto Calculation 80/20 (Fix)--
WITH CategoryRevenue AS (
    -- Langkah 1: Hitung total revenue per kategori
    SELECT 
        product_category,
        SUM(revenue) as total_rev -- Cleaning simbol $
    FROM coffee
    WHERE Month IN (4, 5, 6) -- Filter Q2
    GROUP BY product_category
),
Calculations AS (
    -- Langkah 2, 3, & 4: Hitung running total dan persentase kumulatif
    SELECT 
        product_category,
        total_rev,
        SUM(total_rev) OVER (ORDER BY total_rev DESC) as running_total,
        SUM(total_rev) OVER () as grand_total
    FROM CategoryRevenue
)
-- Langkah 5: Final result dengan persentase
SELECT 
    product_category,
    total_rev,
    (running_total / grand_total) * 100 as cumulative_percentage,
    CASE 
        WHEN (running_total / grand_total) <= 0.80 THEN 'Top 80% (Core)'
        ELSE 'Bottom 20% (Long Tail)'
    END as pareto_classification
FROM Calculations
ORDER BY total_rev DESC;

-- Total transaction & revenue per product category in june (Fix)--
WITH step1 AS(SELECT
	   Product_category,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues
FROM coffee
WHERE MONTH(transaction_date) = 6
GROUP BY 1
) 
SELECT *, sum(transactions) OVER() Total_Transactions,
	  SUM(revenues) OVER() Revenues,
      ROW_NUMBER() OVER(ORDER BY revenues DESC) ranked
FROM step1;

-- TOP 5 Transactions and Revenue of product detail in June (Fix)-- 
WITH step1 AS(SELECT
	   Product_category,
       product_detail,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues
FROM coffee
WHERE MONTH(transaction_date) = 6 AND product_category IN ('Bakery', 'Coffee', 'tea')
GROUP BY 1,2
ORDER BY 1 ASC
), step2 AS(SELECT *, ROW_NUMBER() OVER(PARTITION BY product_category ORDER BY revenues DESC) ranked
FROM step1
)
SELECT * FROM step2
WHERE ranked <= 5;

-- Total transactions and revenue per hour in June (Fix) --
SELECT HOUR(transaction_time) Time_,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues
FROM coffee
WHERE MONTH(transaction_date) = 6
GROUP BY 1
ORDER BY 1 ASC;

-- TOP 3 product category sold by hour (Fix)--
WITH step1 AS(SELECT HOUR(transaction_time) Time_,
	   Product_category,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues
FROM coffee
WHERE MONTH(transaction_date) = 6
GROUP BY 1,2
ORDER BY 1 ASC
) 
, step2 AS(SELECT *, ROW_NUMBER() OVER(PARTITION BY Time_ ORDER BY revenues DESC) ranked
FROM step1
) 
SELECT * FROM step2
WHERE ranked <= 3;

-- TOP 3 product category sold by hour (Fix)--
WITH step1 AS(SELECT HOUR(transaction_time) Time_,
	   Product_category,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues
FROM coffee
WHERE MONTH(transaction_date) = 6
GROUP BY 1,2
ORDER BY 1 ASC
) 
, step2 AS(SELECT *, ROW_NUMBER() OVER(PARTITION BY Time_ ORDER BY revenues DESC) ranked
FROM step1
) 
SELECT * FROM step2
WHERE ranked <= 3;

-- Weekly Transaction and Revenue Performance (June) (Fix)--
WITH weekly AS(SELECT 
    CASE 
        WHEN DAY(transaction_date) BETWEEN 1 AND 7 THEN 'Week 1'
        WHEN DAY(transaction_date) BETWEEN 8 AND 14 THEN 'Week 2'
        WHEN DAY(transaction_date) BETWEEN 15 AND 21 THEN 'Week 3'
        ELSE 'Week 4+' 
    END AS Week_,
    COUNT(transaction_id) AS total_transactions,
    SUM(Revenue) AS total_revenue
FROM coffee
WHERE Month = 6
GROUP BY 1
ORDER BY 1 ASC
) 
, urutan AS(SELECT *, 
	   COALESCE(LAG(total_transactions) OVER(ORDER BY Week_), total_transactions) AS prev_trx,
	   COALESCE(LAG(total_revenue) OVER(ORDER BY Week_), total_revenue) AS prev_revenue
FROM weekly
) 
SELECT *, 
	    ((total_transactions-prev_trx)/prev_trx)*100 AS trx_growth,
         ((total_revenue-prev_revenue)/prev_revenue)*100 AS revenue_growth
FROM urutan;

-- Weekly Transaction & Revenue by store (Fix)--
WITH weekly AS(SELECT store_location,
    CASE 
        WHEN DAY(transaction_date) BETWEEN 1 AND 7 THEN 'Week 1'
        WHEN DAY(transaction_date) BETWEEN 8 AND 14 THEN 'Week 2'
        WHEN DAY(transaction_date) BETWEEN 15 AND 21 THEN 'Week 3'
        ELSE 'Week 4+' 
    END AS Week_,
    COUNT(transaction_id) AS total_transaction,
    SUM(Revenue) AS total_revenue
FROM coffee
WHERE Month = 6
GROUP BY 1,2
ORDER BY 1 ASC
) 
, urutan AS(SELECT *, 
	   COALESCE(LAG(total_transaction) OVER(PARTITION BY store_location ORDER BY Week_), total_transaction) AS prev_trx,
	   COALESCE(LAG(total_revenue) OVER(PARTITION BY store_location ORDER BY Week_), total_revenue) AS prev_revenue
FROM weekly
)
, growth_ AS(SELECT *, 
	    ((total_transaction-prev_trx)/prev_trx)*100 AS trx_growth,
		((total_revenue-prev_revenue)/prev_revenue)*100 AS revenue_growth,
        CASE 
			WHEN prev_revenue > total_revenue THEN 'Decrease'
            WHEN prev_revenue < total_revenue THEN 'Increase'
		ELSE
			'No Growth'
		END AS Trend
FROM urutan
) SELECT store_location, Week_, total_transaction, total_revenue, trx_growth, revenue_growth, Trend
FROM growth_;

-- Week 2 & 3 monitoring at Lower Manhattan store (Fix)-- 
WITH weekly AS(SELECT 
    CASE 
        WHEN DAY(transaction_date) BETWEEN 1 AND 7 THEN 'Week 1'
        WHEN DAY(transaction_date) BETWEEN 8 AND 14 THEN 'Week 2'
        WHEN DAY(transaction_date) BETWEEN 15 AND 21 THEN 'Week 3'
        ELSE 'Week 4+' 
    END AS week_,
    product_category,
    COUNT(transaction_id) AS total_transaction,
    SUM(Revenue) AS total_revenue
FROM coffee
WHERE Month = 6 AND store_location = 'Lower Manhattan'
GROUP BY 1,2
ORDER BY 1 ASC
) SELECT * 
FROM weekly
WHERE week_ IN ('Week 2','Week 3')
ORDER BY 2 ASC;

-- Week 2 & 3 monitoring at Hell's Kitchen store (Fix)-- 
WITH weekly AS(SELECT 
    CASE 
        WHEN DAY(transaction_date) BETWEEN 1 AND 7 THEN 'Week 1'
        WHEN DAY(transaction_date) BETWEEN 8 AND 14 THEN 'Week 2'
        WHEN DAY(transaction_date) BETWEEN 15 AND 21 THEN 'Week 3'
        ELSE 'Week 4+' 
    END AS week_,
    product_category,
    COUNT(transaction_id) AS total_transaction,
    SUM(Revenue) AS total_revenue
FROM coffee
WHERE Month = 6 AND store_location = "Hell's Kitchen"
GROUP BY 1,2
ORDER BY 1 ASC
) SELECT * 
FROM weekly
WHERE week_ IN ('Week 2','Week 3')
ORDER BY 2 ASC;




-- APPENDICES --
SELECT * FROM coffee;
-- Total transaction and Quantity sold --
SELECT COUNT(transaction_id), SUM(transaction_qty), AVG(transaction_qty), SUM(Revenue)
FROM coffee;
-- Store_id and Location --
SELECT DISTINCT store_id, store_location FROM coffee;
-- 
SELECT DISTINCT product_id, product_category, 
COUNT(Product_category) OVER(PARTITION BY product_id),
COUNT(product_category) OVER(ORDER BY product_id)
FROM coffee
ORDER BY 1 ASC;
--
SELECT DISTINCT product_id, product_category, 
COUNT(Product_id) OVER(PARTITION BY product_category)
FROM coffee
ORDER BY 1 ASC;
-- 
SELECT product_category, COUNT(transaction_id) Total_Transaction,
SUM(transaction_qty) Qty_sold, SUM(revenue) Total_revenue, 
AVG(transaction_qty) avg_qty_sold, ROUND(AVG(unit_price),2) price
FROM coffee
GROUP BY 1
ORDER BY 2 DESC;
--
SELECT DISTINCT product_category, product_type,
COUNT(Transaction_id) OVER(PARTITION BY product_type),SUM(Revenue) OVER(PARTITION BY product_type),
SUM(Revenue) OVER()
FROM coffee
ORDER BY 1 ASC;
--
UPDATE coffee
SET product_category = 'Packaged Chocolate'
WHERE product_category = 'Drinking Chocolate';

-- 
SELECT EXTRACT(MONTH FROM transaction_date) Month_, 
	   COUNT(transaction_id) Total_Transaction,
       SUM(revenue) Total_Revenue
FROM coffee
GROUP BY 1
ORDER BY 1 ASC;
-- Kontribusi revenue product category di Januari -- 
WITH step1 AS(SELECT DISTINCT product_category,
COUNT(Transaction_id) OVER(PARTITION BY product_category) Total_Transaksi,
SUM(Revenue) OVER(PARTITION BY product_category) Total_Revenue_cat,
SUM(Revenue) OVER() Total_Revenue
FROM coffee
WHERE MONTH(transaction_date) = 1
ORDER BY 1 ASC
)
SELECT *, ROUND((Total_revenue_cat/Total_Revenue)*100,2) AS Contribution
FROM step1;
-- Kontribusi revenue product category di Februari --
WITH step1 AS(SELECT DISTINCT product_category,
COUNT(Transaction_id) OVER(PARTITION BY product_category) Total_Transaksi,
SUM(Revenue) OVER(PARTITION BY product_category) Total_Revenue_cat,
SUM(Revenue) OVER() Total_Revenue
FROM coffee
WHERE MONTH(transaction_date) = 2
ORDER BY 1 ASC
)
SELECT *, ROUND((Total_revenue_cat/Total_Revenue)*100,2) AS Contribution
FROM step1;
-- February Slump Investigation per Store (Revenue) --
WITH step1 AS(SELECT MONTH(transaction_date) Month_,
       store_location,
       SUM(revenue) Revenue
FROM coffee
WHERE MONTH(transaction_date) IN (1,2)
GROUP BY 1, 2
ORDER BY 2 ASC
), step2 AS(SELECT *, 
	        COALESCE(LAG(Revenue) OVER (PARTITION BY store_location ORDER BY store_location),Revenue) AS Prev_month
FROM step1
)
SELECT *, (Revenue - Prev_month)/prev_month *100  AS Percent_change
FROM step2;
-- February Slump Investigation per Store (Transaction) --
WITH step1 AS(SELECT MONTH(transaction_date) Month_,
       store_location,
       COUNT(transaction_id) Transactions
FROM coffee
WHERE MONTH(transaction_date) IN (1,2)
GROUP BY 1, 2
ORDER BY 2 ASC
), step2 AS(SELECT *, 
	        COALESCE(LAG(Transactions) OVER (PARTITION BY store_location ORDER BY store_location),Transactions) AS Prev_month
FROM step1
)
SELECT *, (Transactions - Prev_month)/prev_month *100  AS Percent_change
FROM step2;
-- February Slump Investigation per product category (Transaction & Revenue) --
WITH step1 AS(SELECT MONTH(transaction_date) Month_,
       product_category,
       COUNT(transaction_id) Transactions
FROM coffee
WHERE MONTH(transaction_date) IN (1,2)
GROUP BY 1, 2
ORDER BY 2 ASC
), step2 AS(SELECT *, 
	        COALESCE(LAG(Transactions) OVER (PARTITION BY product_category ORDER BY product_category),Transactions) AS Prev_month
FROM step1
)
SELECT *, (Transactions - Prev_month)/prev_month *100  AS Percent_change
FROM step2;
-- 
WITH step1 AS(SELECT MONTH(transaction_date) Month_,
       product_category,
       COUNT(transaction_id) Transactions,
       SUM(revenue) Revenue
FROM coffee
WHERE MONTH(transaction_date) IN (1,2)
GROUP BY 1, 2
ORDER BY 2 ASC
), step2 AS(SELECT *, 
	        COALESCE(LAG(Transactions) OVER (PARTITION BY product_category ORDER BY product_category),Transactions) AS Prev_month,
            COALESCE(LAG(Revenue) OVER (PARTITION BY product_category ORDER BY product_category),Revenue) AS Prev_month_rev
FROM step1
)
SELECT *, 
	   (Transactions - Prev_month)/prev_month *100  AS Percent_change,
       Revenue -  Prev_month_rev AS revenue_change
FROM step2;
-- February Slump Investigation per Product_Category (Revenue) --
WITH step1 AS(SELECT MONTH(transaction_date) Month_,
       product_category,
       SUM(revenue) Revenue
FROM coffee
WHERE MONTH(transaction_date) IN (1,2)
GROUP BY 1, 2
ORDER BY 2 ASC
), step2 AS(SELECT *, 
	        COALESCE(LAG(Revenue) OVER (PARTITION BY product_category ORDER BY product_category),Revenue) AS Prev_month
FROM step1
)
SELECT *, (Revenue - Prev_month)/prev_month *100  AS Percent_change
FROM step2;

-- 
SELECT * FROM coffee;

WITH step1 AS(SELECT MONTH(transaction_date) Month_,
       product_category,
       COUNT(transaction_id) Transactions
FROM coffee
WHERE MONTH(transaction_date) IN (1,2)
GROUP BY 1, 2
ORDER BY 2 ASC
), step2 AS(SELECT *, 
	        COALESCE(LAG(Transactions) OVER (PARTITION BY product_category ORDER BY product_category),Transactions) AS Prev_month
FROM step1
)
SELECT *, (Transactions - Prev_month)/prev_month *100  AS Percent_change
FROM step2;
-- 
WITH step1 AS(SELECT MONTH(transaction_date) Month_,
       product_category,
       COUNT(transaction_id) Transactions,
       SUM(revenue) Revenue
FROM coffee
WHERE MONTH(transaction_date) IN (5,6)
GROUP BY 1, 2
ORDER BY 2 ASC
), step2 AS(SELECT *, 
	        COALESCE(LAG(Transactions) OVER (PARTITION BY product_category ORDER BY product_category),Transactions) AS Prev_month,
            COALESCE(LAG(Revenue) OVER (PARTITION BY product_category ORDER BY product_category),Revenue) AS Prev_month_rev
FROM step1
)
SELECT *, 
	   (Transactions - Prev_month)/prev_month *100  AS Percent_change,
       Revenue -  Prev_month_rev AS revenue_change
FROM step2;
-- Transactions and Revenue per Category Q2 2023 --
WITH step1 AS(SELECT MONTH(transaction_date) Month_,
       product_category,
       COUNT(transaction_id) Transactions,
       SUM(revenue) Revenue
FROM coffee
WHERE MONTH(transaction_date) IN (4,5,6)
GROUP BY 1,2
ORDER BY 2 ASC
) 
SELECT *, sum(transactions) OVER() Total_Transactions,
	  SUM(revenue) OVER() Revenues,
      ROW_NUMBER() OVER(PARTITION BY product_category ORDER BY Revenue DESC) ranked
FROM step1;


SELECT * FROM coffee;
-- Total transactions and revenue per hour in Q2 --
SELECT HOUR(transaction_time) waktu,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues
FROM coffee
WHERE MONTH(transaction_date) IN (4,5,6)
GROUP BY 1
ORDER BY 1 ASC;


-- Total transactions and revenue per hour and product category in Q2 -- 
WITH step1 AS(SELECT HOUR(transaction_time) waktu,
	   Product_category,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues
FROM coffee
WHERE MONTH(transaction_date) IN (4,5,6)
GROUP BY 1,2
ORDER BY 1 ASC
) 
SELECT *, ROW_NUMBER() OVER(PARTITION BY WAKTU ORDER BY revenues DESC) ranked
FROM step1;

-- Total transactions and revenue per hour and product category in June -- 
WITH step1 AS(SELECT HOUR(transaction_time) waktu,
	   Product_category,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues
FROM coffee
WHERE MONTH(transaction_date) = 6
GROUP BY 1,2
ORDER BY 1 ASC
) 
SELECT *, ROW_NUMBER() OVER(PARTITION BY WAKTU ORDER BY revenues DESC) ranked
FROM step1;


-- Total transaction & revenue per product category in june --
WITH step1 AS(SELECT
	   Product_category,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues,
       COUNT(transaction_id)*0.1 Target_Additional_Transaction,
       SUM(revenue)/COUNT(transaction_id) AOV
FROM coffee
WHERE MONTH(transaction_date) = 6 AND product_category IN ('Coffee','Tea','Bakery')
GROUP BY 1
), step2 AS(SELECT *,ROUND(Target_additional_transaction*AOV,2)AS Additional_revenue
FROM step1
) SELECT *, additional_revenue+revenues AS New_Revenue, SUM(additional_revenue) OVER() Total_Additional_Revenue
FROM step2;


SELECT * FROM coffee;

-- Transactions and Revenue of product detail in June -- 
WITH step1 AS(SELECT
	   Product_category,
       product_detail,
	   COUNT(transaction_id) transactions,
       SUM(revenue) revenues
FROM coffee
WHERE MONTH(transaction_date) = 6 AND product_category IN ('Bakery', 'Coffee', 'tea')
GROUP BY 1,2
ORDER BY 1 ASC
) 
SELECT *, ROW_NUMBER() OVER(PARTITION BY product_category ORDER BY revenues DESC) ranked
FROM step1;


-- Pareto analysis product detail in june --
WITH CategoryRevenue AS (
    -- Langkah 1: Hitung total revenue per kategori
    SELECT 
        product_category,
        product_detail,
        SUM(revenue) as total_rev -- Cleaning simbol $
    FROM coffee
    WHERE Month = 6  AND product_category IN ('coffee', 'Bakery', 'Tea') -- Filter Q2
    GROUP BY product_category, product_detail
),
Calculations AS (
    -- Langkah 2, 3, & 4: Hitung running total dan persentase kumulatif
    SELECT 
        product_category,
        product_detail,
        total_rev,
        SUM(total_rev) OVER (ORDER BY total_rev DESC) as running_total,
        SUM(total_rev) OVER () as grand_total
    FROM CategoryRevenue
)
-- Langkah 5: Final result dengan persentase
SELECT 
    product_category,
    product_detail,
    total_rev,
    (running_total / grand_total) * 100 as cumulative_percentage,
    CASE 
        WHEN (running_total / grand_total) <= 0.80 THEN 'Top 80% (Core)'
        ELSE 'Bottom 20% (Long Tail)'
    END as pareto_classification
FROM Calculations
ORDER BY total_rev DESC;

SELECT * FROM coffee;

WITH step1 AS(SELECT transaction_date,
	   product_category,
	   COUNT(transaction_id) AS transactions,
       SUM(Revenue) AS revenues
FROM coffee
WHERE transaction_date BETWEEN '2023-06-01' AND '2023-06-07' 
GROUP BY 1, 2
)
SELECT *, 
	   SUM(revenues) OVER(PARTITION BY transaction_date) AS dates_,
       SUM(revenues) OVER() Total_Rev_1st
FROM step1;

-- Weekly Transaction and Revenue Performance (May) --
WITH weekly AS(SELECT 
    CASE 
        WHEN DAY(transaction_date) BETWEEN 1 AND 7 THEN 'Week 1'
        WHEN DAY(transaction_date) BETWEEN 8 AND 14 THEN 'Week 2'
        WHEN DAY(transaction_date) BETWEEN 15 AND 21 THEN 'Week 3'
        ELSE 'Week 4+' 
    END AS Week_,
    COUNT(transaction_id) AS total_transactions,
    SUM(Revenue) AS total_revenue
FROM coffee
WHERE Month = 5
GROUP BY 1
ORDER BY 1 ASC
) 
, urutan AS(SELECT *, 
	   COALESCE(LAG(total_transactions) OVER(ORDER BY Week_), total_transactions) AS prev_trx,
	   COALESCE(LAG(total_revenue) OVER(ORDER BY Week_), total_revenue) AS prev_revenue
FROM weekly
) 
SELECT *, 
	    ((total_transactions-prev_trx)/prev_trx)*100 AS trx_growth,
         ((total_revenue-prev_revenue)/prev_revenue)*100 AS revenue_growth
FROM urutan;


SELECT DISTINCT store_location FROM coffee;




-- 
SELECT store_location, 
		COUNT(transaction_id) AS total_transaksi, 
        SUM(revenue) AS Total_Revenue
FROM coffee
WHERE MONTH(transaction_date) = 6
GROUP BY 1 
ORDER BY 2,3 DESC;

-- Weekly Transaction and Revenue per Product Category --
WITH weekly AS(SELECT 
    CASE 
        WHEN DAY(transaction_date) BETWEEN 1 AND 7 THEN 'Minggu 1'
        WHEN DAY(transaction_date) BETWEEN 8 AND 14 THEN 'Minggu 2'
        WHEN DAY(transaction_date) BETWEEN 15 AND 21 THEN 'Minggu 3'
        ELSE 'Minggu 4+' 
    END AS urutan_minggu,
    product_category, 
    COUNT(transaction_id) AS total_transaksi,
    SUM(Revenue) AS total_revenue
FROM coffee
WHERE Month = 6
GROUP BY 1,2
ORDER BY 1 ASC
)
SELECT *, 
	   SUM(total_revenue) OVER(PARTITION BY urutan_minggu) AS total_Revenues,
       SUM(total_transaksi) OVER(PARTITION BY urutan_minggu) AS total_Transaksi_
FROM weekly
ORDER BY urutan_minggu ASC, total_revenue DESC;

-- 
ALTER TABLE coffee
RENAME COLUMN `WEEKDAY_[0]` TO Weekday_;
SELECT * FROM coffee;
-- 
WITH hari AS (SELECT 
    CASE 
        WHEN DAY(transaction_date) BETWEEN 1 AND 7 THEN 'Minggu 1'
        WHEN DAY(transaction_date) BETWEEN 8 AND 14 THEN 'Minggu 2'
        WHEN DAY(transaction_date) BETWEEN 15 AND 21 THEN 'Minggu 3'
        ELSE 'Minggu 4+' 
    END AS urutan_minggu,
    weekday_,
    COUNT(transaction_id) AS total_transaksi,
    SUM(Revenue) AS total_revenue
FROM coffee
WHERE Month = 6
GROUP BY 1,2
) 
SELECT *, row_number() OVER(PARTITION BY urutan_minggu ORDER BY total_revenue DESC) ranked
FROM hari;

-- Average Transaction Value --
SELECT MONTH(transaction_date),
	   product_category,
	   COUNT(transaction_id) Transactions,
       SUM(revenue) Revenues,
       SUM(revenue)/COUNT(transaction_id) Average_Transaction_Value
FROM coffee
WHERE MONTH(transaction_date) IN (4,5,6)
GROUP BY 1,2
ORDER BY 2 ASC;

SELECT product_category, SUM(revenue)/COUNT(transaction_id) AS AOV
FROM coffee
WHERE month(transaction_date) = 6
GROUP BY 1
ORDER BY 1 ASC;