-- =====================================================================
-- 05. Product analysis: which categories drive revenue and profit?
-- =====================================================================
USE walmart_db;

-- Q13. Revenue, profit, margin and rating by category, with cumulative share (Pareto)
WITH cat AS (
    SELECT
        category,
        COUNT(*)            AS transactions,
        SUM(quantity)       AS units_sold,
        SUM(total_amount)   AS revenue,
        SUM(profit)         AS profit,
        AVG(profit_margin)  AS avg_margin,
        AVG(rating)         AS avg_rating
    FROM walmart
    GROUP BY category
)
SELECT
    category,
    transactions,
    units_sold,
    ROUND(revenue, 0)                                                         AS revenue,
    ROUND(100 * revenue / SUM(revenue) OVER (), 1)                            AS revenue_share_pct,
    ROUND(100 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 1) AS cumulative_pct,
    ROUND(profit, 0)                                                          AS profit,
    ROUND(avg_margin * 100, 1)                                                AS avg_margin_pct,
    ROUND(avg_rating, 2)                                                      AS avg_rating
FROM cat
ORDER BY revenue DESC;

-- Q14. Best-selling category in each branch (by revenue), then how often each category wins
WITH branch_cat AS (
    SELECT
        branch, category, SUM(total_amount) AS revenue,
        RANK() OVER (PARTITION BY branch ORDER BY SUM(total_amount) DESC) AS rnk
    FROM walmart
    GROUP BY branch, category
)
SELECT category, COUNT(*) AS branches_where_top_seller
FROM branch_cat
WHERE rnk = 1
GROUP BY category
ORDER BY branches_where_top_seller DESC;

-- Q15. Highest-rated category in each branch, then how often each category wins
WITH branch_rating AS (
    SELECT
        branch, category, AVG(rating) AS avg_rating,
        RANK() OVER (PARTITION BY branch ORDER BY AVG(rating) DESC) AS rnk
    FROM walmart
    GROUP BY branch, category
)
SELECT category, COUNT(*) AS branches_where_top_rated
FROM branch_rating
WHERE rnk = 1
GROUP BY category
ORDER BY branches_where_top_rated DESC;

-- Q16. Categories above the average category revenue (subquery in HAVING)
SELECT category, ROUND(SUM(total_amount), 0) AS revenue
FROM walmart
GROUP BY category
HAVING SUM(total_amount) > (
    SELECT AVG(cat_revenue)
    FROM (SELECT SUM(total_amount) AS cat_revenue FROM walmart GROUP BY category) AS t
)
ORDER BY revenue DESC;

-- Q17. Category revenue by year (2020-2023, full years only)
--      Food & beverages, Sports & travel and Health & beauty only appear in the
--      Jan-Mar 2019 data, so they are left out here.
SELECT
    category,
    ROUND(SUM(CASE WHEN sale_year = 2020 THEN total_amount ELSE 0 END), 0) AS rev_2020,
    ROUND(SUM(CASE WHEN sale_year = 2021 THEN total_amount ELSE 0 END), 0) AS rev_2021,
    ROUND(SUM(CASE WHEN sale_year = 2022 THEN total_amount ELSE 0 END), 0) AS rev_2022,
    ROUND(SUM(CASE WHEN sale_year = 2023 THEN total_amount ELSE 0 END), 0) AS rev_2023
FROM walmart
WHERE category IN (SELECT DISTINCT category FROM walmart WHERE sale_year >= 2020)
GROUP BY category
ORDER BY rev_2023 DESC;

-- Q18. Profit by category and time of day (where to focus staffing and promotions)
SELECT
    category,
    ROUND(SUM(CASE WHEN time_of_day = 'Morning'   THEN profit ELSE 0 END), 0) AS morning_profit,
    ROUND(SUM(CASE WHEN time_of_day = 'Afternoon' THEN profit ELSE 0 END), 0) AS afternoon_profit,
    ROUND(SUM(CASE WHEN time_of_day = 'Evening'   THEN profit ELSE 0 END), 0) AS evening_profit
FROM walmart
GROUP BY category
ORDER BY SUM(profit) DESC;
