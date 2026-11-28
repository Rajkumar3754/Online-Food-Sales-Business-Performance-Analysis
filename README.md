# 🍔 Online Food Sales Analysis (SQL Server)

An end-to-end SQL project on food delivery data: cleaning raw records, designing a **Star Schema**, and answering key business questions with KPIs and deep-dive analysis.

![SQL Server](https://img.shields.io/badge/SQL%20Server-Microsoft%20SQL%20Server-red?logo=microsoftsqlserver&logoColor=white)
![Data Modelling](https://img.shields.io/badge/Data%20Modelling-Star%20Schema-blue)
![Status](https://img.shields.io/badge/Status-Completed-green)

---

## 📌 Table of Contents
1. [Project Overview](#-project-overview)
2. [Business Requirements](#-business-requirements)
3. [Dataset](#-dataset)
4. [Data Cleaning & Validation](#-data-cleaning--validation)
5. [Dimensional Modelling (Star Schema)](#-dimensional-modelling-star-schema)
6. [KPI Development](#-kpi-development)
7. [Deep-Dive Business Analysis](#-deep-dive-business-analysis)
8. [Project Structure](#-project-structure)
9. [How to Run](#-how-to-run)
10. [Skills Demonstrated](#-skills-demonstrated)
11. [Author](#-author)

---

## 🎯 Project Overview

The raw table `food_delivery_sales` holds food delivery records across states, cities, restaurants, categories and dishes. This project:

- validates and cleans the raw data,
- reshapes it into a **Star Schema** (5 dimensions + 1 fact table),
- computes core KPIs, and
- performs date, location, food-performance, spending and rating analysis using T-SQL.

---

## 📋 Business Requirements

| Area | Requirement |
|------|-------------|
| Data Quality | Null check, blank check, duplicate detection and removal |
| Modelling | Star Schema with dimensions and a central fact table |
| KPIs | Total orders, total revenue, average price, average rating |
| Analysis | Date, location, food performance, customer spend, ratings |

---

## 🗂 Dataset

**Raw table:** `swiggy_data`

| Column | Description |
|--------|-------------|
| `State` | State of the order |
| `City` | City of the order |
| `Order_Date` | Date the order was placed |
| `Restaurant_Name` | Restaurant name |
| `Location` | Area / locality |
| `Category` | Cuisine / category (Indian, Chinese, etc.) |
| `Dish_Name` | Ordered dish |
| `Price_INR` | Dish price in INR |
| `Rating` | Customer rating (1–5) |
| `Rating_Count` | Number of ratings |

---

## 🧹 Data Cleaning & Validation

| Step | Technique |
|------|-----------|
| **Null check** | `SUM(CASE WHEN col IS NULL THEN 1 ELSE 0 END)` for all 10 columns |
| **Blank / empty strings** | `WHERE col = ''` on text columns |
| **Duplicate detection** | `GROUP BY` all business columns + `HAVING COUNT(*) > 1` |
| **Duplicate removal** | `ROW_NUMBER() OVER (PARTITION BY ...)` in a CTE, then `DELETE WHERE rn > 1` (keeps one clean copy) |

```sql
WITH CTE AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY State, City, Order_Date, Restaurant_Name, Location,
                            Category, Dish_Name, Price_INR, Rating, Rating_Count
               ORDER BY (SELECT NULL)
           ) AS rn
    FROM swiggy_data
)
DELETE FROM CTE WHERE rn > 1;
```

---

## ⭐ Dimensional Modelling (Star Schema)

Descriptive attributes live in **dimension tables**; measurable values live in a central **fact table**. This reduces duplication, keeps queries fast and works well with BI tools like Power BI.

### ERD

```mermaid
erDiagram
    dim_date ||--o{ fact_swiggy_orders : date_id
    dim_location ||--o{ fact_swiggy_orders : location_id
    dim_restaurant ||--o{ fact_swiggy_orders : restaurant_id
    dim_category ||--o{ fact_swiggy_orders : category_id
    dim_dish ||--o{ fact_swiggy_orders : dish_id

    dim_date {
        int date_id PK
        date Full_Date
        int Year
        int Month
        varchar Month_Name
        int Quarter
        int Day
        int Week
    }
    dim_location {
        int location_id PK
        varchar State
        varchar City
        varchar Location
    }
    dim_restaurant {
        int restaurant_id PK
        varchar Restaurant_Name
    }
    dim_category {
        int category_id PK
        varchar Category
    }
    dim_dish {
        int dish_id PK
        varchar Dish_Name
    }
    fact_swiggy_orders {
        int order_id PK
        decimal Price_INR
        decimal Rating
        int Rating_Count
        int date_id FK
        int location_id FK
        int restaurant_id FK
        int category_id FK
        int dish_id FK
    }
```

| Table | Type | Contains |
|-------|------|----------|
| `dim_date` | Dimension | Year, Month, Quarter, Week |
| `dim_location` | Dimension | State, City, Location |
| `dim_restaurant` | Dimension | Restaurant_Name |
| `dim_category` | Dimension | Cuisine / Category |
| `dim_dish` | Dimension | Dish_Name |
| `fact_swiggy_orders` | Fact | Price_INR, Rating, Rating_Count + foreign keys |

Each dimension is populated with `SELECT DISTINCT` from the cleaned source, and the fact table is loaded by joining back to every dimension to resolve the keys.

---

## 📊 KPI Development

| KPI | Description |
|-----|-------------|
| Total Orders | `COUNT(*)` on the fact table |
| Total Revenue (INR Million) | `SUM(Price_INR) / 1,000,000` |
| Average Dish Price | `AVG(Price_INR)` |
| Average Rating | `AVG(Rating)` |

---

## 🔍 Deep-Dive Business Analysis

**📅 Date-Based**
- Monthly order trends
- Quarterly order trends
- Year-wise growth
- Day-of-week patterns

**📍 Location-Based**
- Top 10 cities by order volume
- Revenue contribution by state

**🍽 Food Performance**
- Top 10 restaurants by orders
- Top categories (Indian, Chinese, etc.)
- Most ordered dishes
- Cuisine performance (orders + average rating)

**💰 Customer Spending Insights**

Order distribution across spend buckets: `Under 100` · `100–199` · `200–299` · `300–499` · `500+`

**⭐ Ratings Analysis**
- Distribution of dish ratings from 1 to 5

**🚀 Advanced Business Questions** *(window functions, CTEs)*

| # | Business question | Technique |
|---|-------------------|-----------|
| 1 | What is the month-over-month revenue growth? | `LAG()` |
| 2 | How does revenue accumulate over time? | Running total with `SUM() OVER` |
| 3 | What share of yearly revenue does each quarter contribute? | `SUM() OVER (PARTITION BY)` |
| 4 | Do weekends perform better than weekdays? | `CASE` + `DATENAME` |
| 5 | Which categories contribute most to total revenue (%)? | Window total |
| 6 | Who are the top 3 restaurants in each state? | `DENSE_RANK()` |
| 7 | What are the top 5 dishes in each category? | `ROW_NUMBER()` |
| 8 | Which city leads each category by revenue? | `ROW_NUMBER()` |
| 9 | Which cities have the highest average order value and rating? | `GROUP BY` + `HAVING` |
| 10 | Which restaurants are hidden gems (high rating, low volume)? | CTE + subquery |
| 11 | Which popular dishes are poorly rated? | CTE + subquery |
| 12 | Which restaurants lead on rating weighted by rating count? | Weighted average |

---

> 📖 See [`docs/business_questions_and_queries.md`](docs/business_questions_and_queries.md) for every business question paired with its SQL query.

---

## 📁 Project Structure

```
online-food-sales-analysis/
├── README.md
├── sql/
│   └── swiggy_sales_analysis.sql    # cleaning, schema, load, KPIs, analysis
├── docs/
│   └── business_questions_and_queries.md   # 34 business questions with SQL answers
└── (optional) dashboard/            # Power BI file / screenshots
```

The SQL script is divided into 13 numbered sections: preview, validation & cleaning, dimensions, fact table, loading, verification, KPIs, time, location, food performance, price and rating analysis, and advanced business questions.

---

## ▶️ How to Run

1. Install **SQL Server** and **SSMS**.
2. Import your dataset into a database as the table `swiggy_data`.
3. Update the `USE [...]` line at the top of `sql/swiggy_sales_analysis.sql` to your database name.
4. Run the script section by section (top to bottom).

---

## 🛠 Skills Demonstrated

- T-SQL: CTEs, window functions (`ROW_NUMBER`), `CASE`, aggregations, joins, `DATENAME`/`DATEPART`, `FORMAT`
- Data cleaning and validation
- Star Schema / dimensional modelling
- KPI design and business analysis

---

## 👤 Author

**Rajkumar U**
- GitHub: [Rajkumar3754](https://github.com/Rajkumar3754)
- LinkedIn: [linkedin.com/in/raj--kumar2001](https://www.linkedin.com/in/raj--kumar2001)

⭐ If you found this project useful, consider giving it a star!
