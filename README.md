# Walmart Sales Analysis (SQL)

![Project summary](walmart_sales_summary.png)

## What this project does

This project uses SQL to answer one question: **which times, products and customers drive Walmart's sales?**

I loaded about 10,000 Walmart sales records into MySQL, cleaned them, added new time-based columns, and answered 25 business questions.

## The data

- **10,051 sales records** from 100 Walmart branches in 98 cities (2019 to 2023)
- Each row is one sale: branch, city, product category, price, quantity, date, time, payment method, customer rating and profit margin
- Source: [Walmart 10K Sales dataset on Kaggle](https://www.kaggle.com/datasets/najir0123/walmart-10k-sales-datasets)

## What I did

| Step | File | What happens |
|---|---|---|
| 1 | `01_create_and_load.sql` | Create the database and load the raw CSV |
| 2 | `02_data_cleaning.sql` | Remove 51 duplicates and 31 rows with missing values, fix prices like "$74.69" and dates like "05/01/19" |
| 3 | `03_feature_engineering.sql` | Add time of day, day name, month, weekend flag, revenue and profit columns |
| 4 | `04_sales_analysis.sql` | Sales by hour, day, month, year and branch |
| 5 | `05_product_analysis.sql` | Revenue, profit and ratings by product category |
| 6 | `06_customer_analysis.sql` | Payment methods, ratings and basket size |

The output of every query is saved in the `results/` folder.

**SQL skills used:** CTEs, window functions (`ROW_NUMBER`, `RANK`, `NTILE`, `LAG`, running totals, moving averages), `CASE` statements, subqueries, aggregations and date/time functions.

## What I found

**1. The holidays decide the year.**
November and December bring in **55% of each year's revenue**. A holiday month earns about 9 times as much as a normal month. This holds for every year from 2020 to 2023.

**2. Afternoons and evenings are the rush.**
Between **3 pm and 9 pm**, stores make **61% of their revenue** in just 6 of the 18 opening hours.

**3. Weekends are only slightly busier.**
An average weekend day sells only **6% more** than a weekday. Saturday is the best day.

**4. Two categories carry the business.**
Fashion accessories and Home & lifestyle make **81% of revenue**. One of these two is the top seller in every single branch.

**5. Most branches prefer e-wallets.**
E-wallet is the most used payment method in **75 of 100 branches**, and e-wallet users give higher ratings (6.4 vs 5.3 for credit card). Cash is popular in the morning (41% of sales) but almost disappears by evening (4%).

**6. Many branches are shrinking.**
Total revenue grew 7% from 2022 to 2023, but **42 of 100 branches** sold less.

## Recommendations

- Stock up and add staff from August, ahead of the Nov–Dec peak
- Schedule the most staff between 3 pm and 9 pm
- Promote e-wallet payments
- Look into why 42 branches declined in 2023

## A note on the data

The 2019 data only covers January to March and looks different from the other years (all six categories appear, baskets are about 3 times bigger and ratings are higher). From 2020 on, only three categories are sold. To keep comparisons fair, year-over-year and rating comparisons use 2020 to 2023 only.

## Example query

Busiest payment method in each branch, using a window function:

```sql
WITH branch_pay AS (
    SELECT
        branch, payment_method, COUNT(*) AS transactions,
        ROW_NUMBER() OVER (PARTITION BY branch ORDER BY COUNT(*) DESC) AS rn
    FROM walmart
    GROUP BY branch, payment_method
)
SELECT payment_method, COUNT(*) AS branches_where_preferred
FROM branch_pay
WHERE rn = 1
GROUP BY payment_method;
```

## How to run it

1. Download `Walmart.csv` from [Kaggle](https://www.kaggle.com/datasets/najir0123/walmart-10k-sales-datasets) and put it in a `data/` folder
2. Open MySQL Workbench and run `sql/01_create_and_load.sql`
   (or import the CSV into the `walmart_raw` table with the Table Data Import Wizard)
3. Run the other scripts in order, `02` to `06`

**Tools used:** SQL, MySQL, MySQL Workbench
