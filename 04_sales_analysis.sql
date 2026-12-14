-- =====================================================================
-- 04. Sales analysis: when and where does Walmart sell the most?
-- =====================================================================
USE walmart_db;

-- Q1. Overall KPIs
SELECT
    COUNT(*)                       AS transactions,
    SUM(quantity)                  AS units_sold,
    ROUND(SUM(total_amount), 0)    AS total_revenue,
    ROUND(SUM(profit), 0)          AS total_profit,
    ROUND(AVG(total_amount), 2)    AS avg_ticket,
    ROUND(AVG(rating), 2)          AS avg_rating
FROM walmart;

-- Q2. Revenue and share by time of day
SELECT
    time_of_day,
    COUNT(*)                                                         AS transactions,
    ROUND(SUM(total_amount), 0)                                      AS revenue,
    ROUND(100 * SUM(total_amount) / SUM(SUM(total_amount)) OVER (), 1) AS revenue_share_pct,
    ROUND(AVG(total_amount), 2)                                      AS avg_ticket
FROM walmart
GROUP BY time_of_day
ORDER BY revenue DESC;

-- Q3. Revenue by hour, with each hour's share and a running total
WITH hourly AS (
    SELECT sale_hour, COUNT(*) AS transactions, SUM(total_amount) AS revenue
    FROM walmart
    GROUP BY sale_hour
)
SELECT
    sale_hour,
    transactions,
    ROUND(revenue, 0)                                             AS revenue,
    ROUND(100 * revenue / SUM(revenue) OVER (), 1)                AS share_pct,
    ROUND(100 * SUM(revenue) OVER (ORDER BY sale_hour) / SUM(revenue) OVER (), 1) AS cumulative_pct
FROM hourly
ORDER BY sale_hour;

-- Q4. Peak window: share of revenue between 3 pm and 9 pm
SELECT
    ROUND(100 * SUM(CASE WHEN sale_hour BETWEEN 15 AND 20 THEN total_amount END) / SUM(total_amount), 1) AS revenue_pct_3pm_to_9pm,
    ROUND(100 * SUM(CASE WHEN sale_hour BETWEEN 15 AND 20 THEN 1 ELSE 0 END) / COUNT(*), 1)              AS transactions_pct_3pm_to_9pm
FROM walmart;

-- Q5. Revenue by day of the week (ranked)
SELECT
    day_name,
    COUNT(*)                                          AS transactions,
    ROUND(SUM(total_amount), 0)                       AS revenue,
    ROUND(AVG(total_amount), 2)                       AS avg_ticket,
    RANK() OVER (ORDER BY SUM(total_amount) DESC)     AS revenue_rank
FROM walmart
GROUP BY day_name
ORDER BY revenue_rank;

-- Q6. Weekend vs weekday: average revenue per trading day
--     (there are 5 weekdays for every 2 weekend days, so totals alone would mislead)
WITH daily AS (
    SELECT sale_date, is_weekend, SUM(total_amount) AS day_revenue, COUNT(*) AS day_transactions
    FROM walmart
    GROUP BY sale_date, is_weekend
)
SELECT
    CASE WHEN is_weekend = 1 THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    COUNT(*)                          AS trading_days,
    ROUND(AVG(day_revenue), 2)        AS avg_revenue_per_day,
    ROUND(AVG(day_transactions), 2)   AS avg_transactions_per_day
FROM daily
GROUP BY is_weekend;

-- Q7. Monthly revenue trend with month-over-month change (LAG)
--     2019 only covers January to March, so the trend starts in 2020.
WITH monthly AS (
    SELECT
        DATE_FORMAT(sale_date, '%Y-%m') AS sale_month,
        SUM(total_amount)               AS revenue
    FROM walmart
    WHERE sale_year >= 2020
    GROUP BY DATE_FORMAT(sale_date, '%Y-%m')
)
SELECT
    sale_month,
    ROUND(revenue, 0)                                                         AS revenue,
    ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY sale_month))
              / LAG(revenue) OVER (ORDER BY sale_month), 1)                   AS mom_change_pct,
    ROUND(AVG(revenue) OVER (ORDER BY sale_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0) AS rolling_3m_avg
FROM monthly
ORDER BY sale_month;

-- Q7b. Seasonality: what share of each year's revenue comes from each part of the year?
SELECT
    sale_year,
    ROUND(SUM(total_amount), 0)                                                                         AS year_revenue,
    ROUND(100 * SUM(CASE WHEN MONTH(sale_date) BETWEEN 1 AND 7  THEN total_amount ELSE 0 END) / SUM(total_amount), 1) AS jan_jul_pct,
    ROUND(100 * SUM(CASE WHEN MONTH(sale_date) BETWEEN 8 AND 10 THEN total_amount ELSE 0 END) / SUM(total_amount), 1) AS aug_oct_pct,
    ROUND(100 * SUM(CASE WHEN MONTH(sale_date) IN (11, 12)      THEN total_amount ELSE 0 END) / SUM(total_amount), 1) AS nov_dec_pct
FROM walmart
WHERE sale_year >= 2020
GROUP BY sale_year
ORDER BY sale_year;

-- Q7c. Average month: transactions and revenue per calendar month (2020-2023)
SELECT
    MONTH(sale_date)                         AS month_no,
    MONTHNAME(MIN(sale_date))                AS month_name,
    ROUND(COUNT(*) / 4, 0)                   AS avg_transactions,
    ROUND(SUM(total_amount) / 4, 0)          AS avg_revenue
FROM walmart
WHERE sale_year >= 2020
GROUP BY MONTH(sale_date)
ORDER BY month_no;

-- Q8. Revenue by year
SELECT
    sale_year,
    COUNT(*)                      AS transactions,
    ROUND(SUM(total_amount), 0)   AS revenue,
    ROUND(AVG(total_amount), 2)   AS avg_ticket
FROM walmart
GROUP BY sale_year
ORDER BY sale_year;

-- Q9. Top 10 branches by revenue, with cumulative share of total revenue
WITH branch_rev AS (
    SELECT branch, city, SUM(total_amount) AS revenue
    FROM walmart
    GROUP BY branch, city
),
ranked AS (
    SELECT
        branch, city, revenue,
        ROW_NUMBER() OVER (ORDER BY revenue DESC)                          AS revenue_rank,
        100 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER () AS cumulative_pct
    FROM branch_rev
)
SELECT revenue_rank, branch, city, ROUND(revenue, 0) AS revenue, ROUND(cumulative_pct, 1) AS cumulative_pct
FROM ranked
WHERE revenue_rank <= 10
ORDER BY revenue_rank;

-- Q10. How concentrated is revenue across the 100 branches?
WITH branch_rev AS (
    SELECT branch, SUM(total_amount) AS revenue FROM walmart GROUP BY branch
),
tiers AS (
    SELECT revenue, NTILE(5) OVER (ORDER BY revenue DESC) AS quintile FROM branch_rev
)
SELECT
    CONCAT('Branches ranked ', (quintile - 1) * 20 + 1, '-', quintile * 20) AS branch_group,
    COUNT(*)                                                       AS branches,
    ROUND(SUM(revenue), 0)                                         AS revenue,
    ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1)       AS revenue_share_pct
FROM tiers
GROUP BY quintile
ORDER BY quintile;

-- Q11. Branches whose revenue fell from 2022 to 2023 (5 biggest drops)
WITH yearly AS (
    SELECT
        branch,
        SUM(CASE WHEN sale_year = 2022 THEN total_amount ELSE 0 END) AS rev_2022,
        SUM(CASE WHEN sale_year = 2023 THEN total_amount ELSE 0 END) AS rev_2023
    FROM walmart
    GROUP BY branch
)
SELECT
    branch,
    ROUND(rev_2022, 0)                                AS rev_2022,
    ROUND(rev_2023, 0)                                AS rev_2023,
    ROUND(100 * (rev_2023 - rev_2022) / rev_2022, 1)  AS change_pct
FROM yearly
WHERE rev_2023 < rev_2022
ORDER BY change_pct
LIMIT 5;

-- Q12. How many branches grew vs declined from 2022 to 2023?
WITH yearly AS (
    SELECT
        branch,
        SUM(CASE WHEN sale_year = 2022 THEN total_amount ELSE 0 END) AS rev_2022,
        SUM(CASE WHEN sale_year = 2023 THEN total_amount ELSE 0 END) AS rev_2023
    FROM walmart
    GROUP BY branch
)
SELECT
    SUM(CASE WHEN rev_2023 > rev_2022 THEN 1 ELSE 0 END)   AS branches_grew,
    SUM(CASE WHEN rev_2023 < rev_2022 THEN 1 ELSE 0 END)   AS branches_declined,
    ROUND(100 * (SUM(rev_2023) - SUM(rev_2022)) / SUM(rev_2022), 1) AS total_change_pct
FROM yearly;
