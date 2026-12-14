-- =====================================================================
-- 06. Customer analysis: how do customers pay, and how satisfied are they?
-- (The dataset has no customer IDs, so customer behaviour is read through
--  payment method, basket size, timing and ratings.)
-- =====================================================================
USE walmart_db;

-- Q19. Payment methods: transactions, units, revenue and rating
SELECT
    payment_method,
    COUNT(*)                                                    AS transactions,
    ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)            AS transaction_share_pct,
    SUM(quantity)                                               AS units_sold,
    ROUND(SUM(total_amount), 0)                                 AS revenue,
    ROUND(AVG(total_amount), 2)                                 AS avg_ticket,
    ROUND(AVG(rating), 2)                                       AS avg_rating
FROM walmart
GROUP BY payment_method
ORDER BY transactions DESC;

-- Q20. Most common payment method in each branch, then how many branches prefer each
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
GROUP BY payment_method
ORDER BY branches_where_preferred DESC;

-- Q21. Payment method by time of day (share of each time slot)
SELECT
    time_of_day,
    ROUND(100 * SUM(CASE WHEN payment_method = 'Credit card' THEN 1 ELSE 0 END) / COUNT(*), 1) AS credit_card_pct,
    ROUND(100 * SUM(CASE WHEN payment_method = 'Ewallet'     THEN 1 ELSE 0 END) / COUNT(*), 1) AS ewallet_pct,
    ROUND(100 * SUM(CASE WHEN payment_method = 'Cash'        THEN 1 ELSE 0 END) / COUNT(*), 1) AS cash_pct
FROM walmart
GROUP BY time_of_day
ORDER BY FIELD(time_of_day, 'Morning', 'Afternoon', 'Evening');

-- Q22. Busiest day of the week in each branch, then how many branches peak on each day
WITH branch_day AS (
    SELECT
        branch, day_name, COUNT(*) AS transactions,
        RANK() OVER (PARTITION BY branch ORDER BY COUNT(*) DESC) AS rnk
    FROM walmart
    GROUP BY branch, day_name
)
SELECT day_name, COUNT(*) AS branches_peaking
FROM branch_day
WHERE rnk = 1
GROUP BY day_name
ORDER BY branches_peaking DESC;

-- Q23. Customer satisfaction by payment method and category (2020-2023)
--      2019 ratings run much higher (different data source), so they are excluded
--      to keep the comparison fair.
SELECT
    payment_method,
    COUNT(*)                                                               AS transactions,
    ROUND(AVG(rating), 2)                                                  AS avg_rating,
    ROUND(100 * SUM(CASE WHEN rating < 5 THEN 1 ELSE 0 END) / COUNT(*), 1) AS low_rating_pct
FROM walmart
WHERE sale_year >= 2020
GROUP BY payment_method
ORDER BY avg_rating DESC;

SELECT
    category,
    COUNT(*)                                                               AS transactions,
    ROUND(AVG(rating), 2)                                                  AS avg_rating,
    ROUND(100 * SUM(CASE WHEN rating < 5 THEN 1 ELSE 0 END) / COUNT(*), 1) AS low_rating_pct
FROM walmart
WHERE sale_year >= 2020
GROUP BY category
ORDER BY avg_rating DESC;

-- Q24. Rating spread by city: min, max and average rating per category (top 10 cities by revenue)
WITH top_cities AS (
    SELECT city FROM walmart GROUP BY city ORDER BY SUM(total_amount) DESC LIMIT 10
)
SELECT
    w.city,
    ROUND(MIN(w.rating), 1)  AS min_rating,
    ROUND(MAX(w.rating), 1)  AS max_rating,
    ROUND(AVG(w.rating), 2)  AS avg_rating
FROM walmart w
JOIN top_cities t ON t.city = w.city
GROUP BY w.city
ORDER BY avg_rating DESC;

-- Q25. Basket size: share of transactions by number of units bought
SELECT
    CASE
        WHEN quantity = 1 THEN '1 unit'
        WHEN quantity BETWEEN 2 AND 3 THEN '2-3 units'
        WHEN quantity BETWEEN 4 AND 6 THEN '4-6 units'
        ELSE '7+ units'
    END                                                  AS basket_size,
    COUNT(*)                                             AS transactions,
    ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)     AS share_pct,
    ROUND(AVG(total_amount), 2)                          AS avg_ticket
FROM walmart
GROUP BY basket_size
ORDER BY MIN(quantity);
