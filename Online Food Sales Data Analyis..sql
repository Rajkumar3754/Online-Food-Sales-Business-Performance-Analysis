/* =====================================================================
   PROJECT : Online Food Sales Analysis
   DATABASE: SQL Server
   TABLE   : [dbo].[Food Delivery sales]  (raw data)

   CONTENTS
   1. Data Preview
   2. Data Validation & Cleaning
   3. Star Schema - Dimension Tables
   4. Star Schema - Fact Table
   5. Load Data into Dimensions
   6. Load Data into Fact Table
   7. Verify Loaded Data
   8. KPIs
   9. Time Analysis
   10. Location Analysis
   11. Restaurant, Category & Dish Analysis
   12. Price & Rating Analysis
   13. Advanced Business Questions
   ===================================================================== */

USE [Online Food Sales Analysis];
GO


/* =====================================================================
   1. DATA PREVIEW
   ===================================================================== */
SELECT TOP (1000)
       [State], [City], [Order_Date], [Restaurant_Name], [Location],
       [Category], [Dish_Name], [Price_INR], [Rating], [Rating_Count]
FROM [dbo].[Food Delivery sales];
GO


/* =====================================================================
   2. DATA VALIDATION & CLEANING
   ===================================================================== */

-- 2.1 Null check (count of NULLs per column)
SELECT
    SUM(CASE WHEN State           IS NULL THEN 1 ELSE 0 END) AS null_state,
    SUM(CASE WHEN City            IS NULL THEN 1 ELSE 0 END) AS null_city,
    SUM(CASE WHEN Order_Date      IS NULL THEN 1 ELSE 0 END) AS null_order_date,
    SUM(CASE WHEN Restaurant_Name IS NULL THEN 1 ELSE 0 END) AS null_restaurant,
    SUM(CASE WHEN Location        IS NULL THEN 1 ELSE 0 END) AS null_location,
    SUM(CASE WHEN Category        IS NULL THEN 1 ELSE 0 END) AS null_category,
    SUM(CASE WHEN Dish_Name       IS NULL THEN 1 ELSE 0 END) AS null_dish,
    SUM(CASE WHEN Price_INR       IS NULL THEN 1 ELSE 0 END) AS null_price,
    SUM(CASE WHEN Rating          IS NULL THEN 1 ELSE 0 END) AS null_rating,
    SUM(CASE WHEN Rating_Count    IS NULL THEN 1 ELSE 0 END) AS null_rating_count
FROM [dbo].[Food Delivery sales];
GO

-- 2.2 Blank / empty string check
SELECT *
FROM [dbo].[Food Delivery sales]
WHERE State           = ''
   OR City            = ''
   OR Restaurant_Name = ''
   OR Location        = ''
   OR Category        = ''
   OR Dish_Name       = '';
GO

-- 2.3 Duplicate detection
SELECT
    State, City, Order_Date, Restaurant_Name, Location,
    Category, Dish_Name, Price_INR, Rating, Rating_Count,
    COUNT(*) AS count_of_duplicate
FROM [dbo].[Food Delivery sales]
GROUP BY
    State, City, Order_Date, Restaurant_Name, Location,
    Category, Dish_Name, Price_INR, Rating, Rating_Count
HAVING COUNT(*) > 1;
GO

-- 2.4 Duplicate removal (keeps one copy of each row)
WITH CTE AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY State, City, Order_Date, Restaurant_Name, Location,
                            Category, Dish_Name, Price_INR, Rating, Rating_Count
               ORDER BY (SELECT NULL)
           ) AS rn
    FROM [dbo].[Food Delivery sales]
)
DELETE FROM CTE
WHERE rn > 1;
GO


/* =====================================================================
   3. STAR SCHEMA - DIMENSION TABLES
   ===================================================================== */

-- 3.1 dim_date
CREATE TABLE dim_date (
    date_id    INT IDENTITY(1,1) PRIMARY KEY,
    Full_Date  DATE,
    Year       INT,
    Month      INT,
    Month_Name VARCHAR(20),
    Quarter    INT,
    Day        INT,
    Week       INT
);

-- 3.2 dim_location
CREATE TABLE dim_location (
    location_id INT IDENTITY(1,1) PRIMARY KEY,
    State       VARCHAR(100),
    City        VARCHAR(100),
    Location    VARCHAR(200)
);

-- 3.3 dim_restaurant
CREATE TABLE dim_restaurant (
    restaurant_id   INT IDENTITY(1,1) PRIMARY KEY,
    Restaurant_Name VARCHAR(200)
);

-- 3.4 dim_category
CREATE TABLE dim_category (
    category_id INT IDENTITY(1,1) PRIMARY KEY,
    Category    VARCHAR(200)
);

-- 3.5 dim_dish
CREATE TABLE dim_dish (
    dish_id   INT IDENTITY(1,1) PRIMARY KEY,
    Dish_Name VARCHAR(200)
);
GO


/* =====================================================================
   4. STAR SCHEMA - FACT TABLE
   ===================================================================== */


CREATE TABLE fact_foods_orders (
    order_id      INT IDENTITY(1,1) PRIMARY KEY,

    -- Measures
    Price_INR     DECIMAL(10,2),
    Rating        DECIMAL(4,2),
    Rating_Count  INT,

    -- Foreign keys
    date_id       INT,
    location_id   INT,
    restaurant_id INT,
    category_id   INT,
    dish_id       INT,

    FOREIGN KEY (date_id)       REFERENCES dim_date(date_id),
    FOREIGN KEY (location_id)   REFERENCES dim_location(location_id),
    FOREIGN KEY (restaurant_id) REFERENCES dim_restaurant(restaurant_id),
    FOREIGN KEY (category_id)   REFERENCES dim_category(category_id),
    FOREIGN KEY (dish_id)       REFERENCES dim_dish(dish_id)
);
GO


/* =====================================================================
   5. LOAD DATA INTO DIMENSIONS
   ===================================================================== */

-- 5.1 dim_date
INSERT INTO dim_date (Full_Date, Year, Month, Month_Name, Quarter, Day, Week)
SELECT DISTINCT
    Order_Date,
    YEAR(Order_Date),
    MONTH(Order_Date),
    DATENAME(MONTH, Order_Date),
    DATEPART(QUARTER, Order_Date),
    DAY(Order_Date),
    DATEPART(WEEK, Order_Date)
FROM [dbo].[Food Delivery sales];

select* from dim_date;

-- 5.2 dim_location
INSERT INTO dim_location (State, City, Location)
SELECT DISTINCT State, City, Location
FROM [dbo].[Food Delivery sales];

-- 5.3 dim_restaurant
INSERT INTO dim_restaurant (Restaurant_Name)
SELECT DISTINCT Restaurant_Name
FROM [dbo].[Food Delivery sales];

-- 5.4 dim_category
INSERT INTO dim_category (Category)
SELECT DISTINCT Category
FROM [dbo].[Food Delivery sales];

-- 5.5 dim_dish
INSERT INTO dim_dish (Dish_Name)
SELECT DISTINCT Dish_Name
FROM [dbo].[Food Delivery sales];
GO


/* =====================================================================
   6. LOAD DATA INTO FACT TABLE
   ===================================================================== */
INSERT INTO fact_foods_orders
    (date_id, Price_INR, Rating, Rating_Count,
     location_id, restaurant_id, category_id, dish_id)
SELECT
    dd.date_id,
    s.Price_INR,
    s.Rating,
    s.Rating_Count,
    dl.location_id,
    dr.restaurant_id,
    dc.category_id,
    dsh.dish_id
FROM [dbo].[Food Delivery sales] s
JOIN dim_date       dd  ON dd.Full_Date = s.Order_Date
JOIN dim_location   dl  ON dl.State = s.State
                       AND dl.City = s.City
                       AND dl.Location = s.Location
JOIN dim_restaurant dr  ON dr.Restaurant_Name = s.Restaurant_Name
JOIN dim_category   dc  ON dc.Category = s.Category
JOIN dim_dish       dsh ON dsh.Dish_Name = s.Dish_Name;
GO


/* =====================================================================
   7. VERIFY LOADED DATA
   ===================================================================== */
SELECT * FROM dim_date;
SELECT * FROM dim_location;
SELECT * FROM dim_restaurant;
SELECT * FROM dim_category;
SELECT * FROM dim_dish;
SELECT * FROM fact_foods_orders;

-- Full joined view
SELECT *
FROM fact_foods_orders f
JOIN dim_date       d  ON f.date_id       = d.date_id
JOIN dim_location   l  ON f.location_id   = l.location_id
JOIN dim_restaurant r  ON f.restaurant_id = r.restaurant_id
JOIN dim_category   c  ON f.category_id   = c.category_id
JOIN dim_dish       di ON f.dish_id       = di.dish_id;
GO


/* =====================================================================
   8. KPIs
   ===================================================================== */

-- 8.1 Total orders
SELECT COUNT(*) AS Total_Orders
FROM fact_foods_orders;

-- 8.2 Total revenue (INR Million)
SELECT FORMAT(SUM(CONVERT(FLOAT, Price_INR)) / 1000000, 'N2') + ' INR Million' AS Total_Revenue
FROM fact_foods_orders;

-- 8.3 Average dish price
SELECT FORMAT(AVG(CONVERT(FLOAT, Price_INR)), 'N2') + ' INR' AS Avg_Dish_Price
FROM fact_foods_orders;

-- 8.4 Average rating
SELECT AVG(Rating) AS Avg_Rating
FROM fact_foods_orders;
GO


/* =====================================================================
   9. TIME ANALYSIS
   ===================================================================== */

-- 9.1 Monthly order count
SELECT
    d.Year,
    d.Month,
    d.Month_Name,
    COUNT(*) AS Total_Orders
FROM fact_foods_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.Year, d.Month, d.Month_Name
ORDER BY COUNT(*) DESC;

-- 9.2 Monthly revenue
SELECT
    d.Year,
    d.Month,
    d.Month_Name,
    SUM(f.Price_INR) AS Total_Revenue
FROM fact_foods_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.Year, d.Month, d.Month_Name
ORDER BY SUM(f.Price_INR) DESC;

-- 9.3 Quarterly trend
SELECT
    d.Year,
    d.Quarter,
    COUNT(*) AS Total_Orders
FROM fact_foods_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.Year, d.Quarter
ORDER BY COUNT(*) DESC;

-- 9.4 Yearly trend
-- (fixed: original grouped by quarter too, so it was not a yearly view)
SELECT
    d.Year,
    COUNT(*) AS Total_Orders
FROM fact_foods_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.Year
ORDER BY d.Year;

-- 9.5 Orders by day of week (Mon-Sun)
SELECT
    DATENAME(WEEKDAY, d.Full_Date) AS day_name,
    COUNT(*)                       AS total_orders
FROM fact_foods_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY DATENAME(WEEKDAY, d.Full_Date), DATEPART(WEEKDAY, d.Full_Date)
ORDER BY DATEPART(WEEKDAY, d.Full_Date);
GO


/* =====================================================================
   10. LOCATION ANALYSIS
   ===================================================================== */

-- 10.1 Top 10 cities by revenue
-- (original alias was "Total_Orders" but the query sums Price_INR = revenue)
SELECT TOP 10
    l.City,
    SUM(f.Price_INR) AS Total_Revenue
FROM fact_foods_orders f
JOIN dim_location l ON l.location_id = f.location_id
GROUP BY l.City
ORDER BY SUM(f.Price_INR) DESC;

-- 10.2 Top 10 cities by order volume
SELECT TOP 10
    l.City,
    COUNT(*) AS Total_Orders
FROM fact_foods_orders f
JOIN dim_location l ON l.location_id = f.location_id
GROUP BY l.City
ORDER BY COUNT(*) DESC;

-- 10.3 Revenue contribution by state
-- (fixed: original selected State but grouped by City, which errors in SQL Server)
SELECT
    l.State,
    SUM(f.Price_INR) AS Total_Revenue
FROM fact_foods_orders f
JOIN dim_location l ON l.location_id = f.location_id
GROUP BY l.State
ORDER BY SUM(f.Price_INR) DESC;
GO


/* =====================================================================
   11. RESTAURANT, CATEGORY & DISH ANALYSIS
   ===================================================================== */

-- 11.1 Top 10 restaurants by revenue
SELECT TOP 10
    r.Restaurant_Name,
    SUM(f.Price_INR) AS Total_Revenue
FROM fact_foods_orders f
JOIN dim_restaurant r ON r.restaurant_id = f.restaurant_id
GROUP BY r.Restaurant_Name
ORDER BY SUM(f.Price_INR) DESC;

-- 11.2 Top 10 restaurants by order volume
SELECT TOP 10
    r.Restaurant_Name,
    COUNT(*) AS Total_Orders
FROM fact_foods_orders f
JOIN dim_restaurant r ON r.restaurant_id = f.restaurant_id
GROUP BY r.Restaurant_Name
ORDER BY COUNT(*) DESC;

-- 11.3 Top categories by order volume
SELECT
    c.Category,
    COUNT(*) AS total_orders
FROM fact_foods_orders f
JOIN dim_category c ON f.category_id = c.category_id
GROUP BY c.Category
ORDER BY total_orders DESC;

-- 11.4 Most ordered dishes
SELECT
    d.Dish_Name,
    COUNT(*) AS order_count
FROM fact_foods_orders f
JOIN dim_dish d ON f.dish_id = d.dish_id
GROUP BY d.Dish_Name
ORDER BY order_count DESC;

-- 11.5 Cuisine performance (orders + average rating)
SELECT
    c.Category,
    COUNT(*)      AS total_orders,
    AVG(f.Rating) AS avg_rating
FROM fact_foods_orders f
JOIN dim_category c ON f.category_id = c.category_id
GROUP BY c.Category
ORDER BY avg_rating DESC;
GO


/* =====================================================================
   12. PRICE & RATING ANALYSIS
   ===================================================================== */

-- 12.1 Total orders by price range
SELECT
    CASE
        WHEN Price_INR <  100 THEN 'Under 100'
        WHEN Price_INR <  200 THEN '100 - 199'
        WHEN Price_INR <  300 THEN '200 - 299'
        WHEN Price_INR <  500 THEN '300 - 499'
        ELSE '500+'
    END AS price_range,
    COUNT(*) AS total_orders
FROM fact_foods_orders
GROUP BY
    CASE
        WHEN Price_INR <  100 THEN 'Under 100'
        WHEN Price_INR <  200 THEN '100 - 199'
        WHEN Price_INR <  300 THEN '200 - 299'
        WHEN Price_INR <  500 THEN '300 - 499'
        ELSE '500+'
    END
ORDER BY total_orders DESC;

-- 12.2 Rating distribution (1-5)
SELECT
    Rating,
    COUNT(*) AS rating_count
FROM fact_foods_orders
GROUP BY Rating
ORDER BY Rating;
GO


/* =====================================================================
   13. ADVANCED BUSINESS QUESTIONS
   (run on the cleaned raw table [dbo].[Food Delivery sales];
    run section 2 first so duplicates are removed)
   ===================================================================== */

-- 13.1 Month-over-month revenue growth  (LAG)
WITH monthly AS (
    SELECT YEAR(Order_Date) AS Year, MONTH(Order_Date) AS Month,
           DATENAME(MONTH, Order_Date) AS Month_Name,
           SUM(Price_INR) AS revenue
    FROM [dbo].[Food Delivery sales]
    GROUP BY YEAR(Order_Date), MONTH(Order_Date), DATENAME(MONTH, Order_Date)
)
SELECT Year, Month, Month_Name, revenue,
       LAG(revenue) OVER (ORDER BY Year, Month) AS prev_month_revenue,
       CAST((revenue - LAG(revenue) OVER (ORDER BY Year, Month)) * 100.0
            / NULLIF(LAG(revenue) OVER (ORDER BY Year, Month), 0) AS DECIMAL(10,2)) AS mom_growth_pct
FROM monthly
ORDER BY Year, Month;
GO

-- 13.2 Revenue accumulation over time  (running total)
WITH monthly AS (
    SELECT YEAR(Order_Date) AS Year, MONTH(Order_Date) AS Month,
           DATENAME(MONTH, Order_Date) AS Month_Name,
           SUM(Price_INR) AS revenue
    FROM [dbo].[Food Delivery sales]
    GROUP BY YEAR(Order_Date), MONTH(Order_Date), DATENAME(MONTH, Order_Date)
)
SELECT Year, Month, Month_Name, revenue,
       SUM(revenue) OVER (ORDER BY Year, Month ROWS UNBOUNDED PRECEDING) AS cumulative_revenue
FROM monthly
ORDER BY Year, Month;
GO

-- 13.3 Quarter's share of yearly revenue  (SUM OVER PARTITION BY)
SELECT YEAR(Order_Date) AS Year,
       DATEPART(QUARTER, Order_Date) AS Quarter,
       SUM(Price_INR) AS revenue,
       CAST(SUM(Price_INR) * 100.0
            / SUM(SUM(Price_INR)) OVER (PARTITION BY YEAR(Order_Date)) AS DECIMAL(5,2)) AS pct_of_year
FROM [dbo].[Food Delivery sales]
GROUP BY YEAR(Order_Date), DATEPART(QUARTER, Order_Date)
ORDER BY Year, Quarter;
GO

-- 13.4 Weekend vs weekday  (CASE + DATENAME; assumes English day names)
SELECT
    CASE WHEN DATENAME(WEEKDAY, Order_Date) IN ('Saturday', 'Sunday')
         THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    COUNT(*)       AS total_orders,
    SUM(Price_INR) AS total_revenue,
    AVG(Price_INR) AS avg_order_value
FROM [dbo].[Food Delivery sales]
GROUP BY CASE WHEN DATENAME(WEEKDAY, Order_Date) IN ('Saturday', 'Sunday')
              THEN 'Weekend' ELSE 'Weekday' END;
GO

-- 13.5 Category contribution to total revenue (%)  (window total)
SELECT Category,
       SUM(Price_INR) AS revenue,
       CAST(SUM(Price_INR) * 100.0 / SUM(SUM(Price_INR)) OVER () AS DECIMAL(5,2)) AS pct_of_total
FROM [dbo].[Food Delivery sales]
GROUP BY Category
ORDER BY revenue DESC;
GO

-- 13.6 Top 3 restaurants in each state  (DENSE_RANK)
WITH ranked AS (
    SELECT State, Restaurant_Name,
           SUM(Price_INR) AS revenue,
           DENSE_RANK() OVER (PARTITION BY State ORDER BY SUM(Price_INR) DESC) AS rnk
    FROM [dbo].[Food Delivery sales]
    GROUP BY State, Restaurant_Name
)
SELECT State, Restaurant_Name, revenue, rnk
FROM ranked
WHERE rnk <= 3
ORDER BY State, rnk;
GO

-- 13.7 Top 5 dishes in each category  (ROW_NUMBER)
WITH ranked AS (
    SELECT Category, Dish_Name,
           COUNT(*) AS total_orders,
           ROW_NUMBER() OVER (PARTITION BY Category ORDER BY COUNT(*) DESC) AS rn
    FROM [dbo].[Food Delivery sales]
    GROUP BY Category, Dish_Name
)
SELECT Category, Dish_Name, total_orders, rn
FROM ranked
WHERE rn <= 5
ORDER BY Category, rn;
GO

-- 13.8 City leading each category by revenue  (ROW_NUMBER)
WITH ranked AS (
    SELECT Category, City,
           SUM(Price_INR) AS revenue,
           ROW_NUMBER() OVER (PARTITION BY Category ORDER BY SUM(Price_INR) DESC) AS rn
    FROM [dbo].[Food Delivery sales]
    GROUP BY Category, City
)
SELECT Category, City, revenue
FROM ranked
WHERE rn = 1
ORDER BY revenue DESC;
GO

-- 13.9 Cities with highest average order value and rating  (GROUP BY + HAVING)
SELECT City,
       COUNT(*)       AS total_orders,
       AVG(Price_INR) AS avg_order_value,
       AVG(Rating)    AS avg_rating
FROM [dbo].[Food Delivery sales]
GROUP BY City
HAVING COUNT(*) >= 50            -- adjust threshold to your data
ORDER BY avg_order_value DESC;
GO

-- 13.10 Hidden gems: high rating, low volume  (CTE + subquery)
WITH rest AS (
    SELECT Restaurant_Name,
           COUNT(*)    AS total_orders,
           AVG(Rating) AS avg_rating
    FROM [dbo].[Food Delivery sales]
    GROUP BY Restaurant_Name
)
SELECT Restaurant_Name, total_orders, avg_rating
FROM rest
WHERE avg_rating >= 4.5
  AND total_orders < (SELECT AVG(total_orders * 1.0) FROM rest)
ORDER BY avg_rating DESC, total_orders ASC;
GO

-- 13.11 Popular dishes that are poorly rated  (CTE + subquery)
WITH dish AS (
    SELECT Dish_Name,
           COUNT(*)    AS total_orders,
           AVG(Rating) AS avg_rating
    FROM [dbo].[Food Delivery sales]
    GROUP BY Dish_Name
)
SELECT Dish_Name, total_orders, avg_rating
FROM dish
WHERE avg_rating < 3.5
  AND total_orders >= (SELECT AVG(total_orders * 1.0) FROM dish)
ORDER BY total_orders DESC;
GO

-- 13.12 Restaurants leading on rating weighted by rating count  (weighted average)
SELECT TOP 10 Restaurant_Name,
       SUM(Rating_Count) AS total_ratings,
       CAST(SUM(Rating * Rating_Count) * 1.0
            / NULLIF(SUM(Rating_Count), 0) AS DECIMAL(4,2)) AS weighted_rating
FROM [dbo].[Food Delivery sales]
GROUP BY Restaurant_Name
HAVING SUM(Rating_Count) > 0
ORDER BY weighted_rating DESC, total_ratings DESC;
GO
