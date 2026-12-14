-- =====================================================================
-- 02. Data cleaning
-- =====================================================================
USE walmart_db;

-- Data quality checks on the raw table ----------------------------------
SELECT
    COUNT(*)                                                    AS total_rows,
    COUNT(DISTINCT invoice_id)                                  AS unique_invoices,
    COUNT(*) - COUNT(DISTINCT invoice_id)                       AS duplicate_rows,
    SUM(CASE WHEN unit_price = '' OR unit_price IS NULL THEN 1 ELSE 0 END) AS missing_price,
    SUM(CASE WHEN quantity   = '' OR quantity   IS NULL THEN 1 ELSE 0 END) AS missing_quantity
FROM walmart_raw;

-- Build the clean table --------------------------------------------------
-- * removes duplicate invoices with ROW_NUMBER() (window function)
-- * drops rows with no price or quantity
-- * converts "$74.69" -> 74.69, "05/01/19" -> 2019-01-05, text -> numbers
DROP TABLE IF EXISTS walmart;
CREATE TABLE walmart AS
SELECT
    CAST(invoice_id AS UNSIGNED)                              AS invoice_id,
    TRIM(branch)                                              AS branch,
    TRIM(city)                                                AS city,
    TRIM(category)                                            AS category,
    CAST(REPLACE(unit_price, '$', '') AS DECIMAL(10, 2))      AS unit_price,
    CAST(CAST(quantity AS DECIMAL(10, 2)) AS UNSIGNED)        AS quantity,
    STR_TO_DATE(sale_date, '%d/%m/%y')                        AS sale_date,
    CAST(sale_time AS TIME)                                   AS sale_time,
    TRIM(payment_method)                                      AS payment_method,
    CAST(rating AS DECIMAL(3, 1))                             AS rating,
    CAST(TRIM(TRAILING '\r' FROM profit_margin) AS DECIMAL(4, 2)) AS profit_margin
FROM (
    SELECT
        r.*,
        ROW_NUMBER() OVER (PARTITION BY invoice_id ORDER BY invoice_id) AS rn
    FROM walmart_raw r
) AS ranked
WHERE rn = 1
  AND unit_price <> ''
  AND quantity   <> '';

ALTER TABLE walmart ADD PRIMARY KEY (invoice_id);

-- Coverage check: rows per year and category
-- Finding: 2019 only covers January-March and looks like a different source
-- (all 6 categories evenly, ~3x bigger baskets, higher ratings). From 2020 on,
-- only 3 categories are sold. Year-over-year and rating comparisons below use 2020-2023.
SELECT
    YEAR(sale_date)                                   AS sale_year,
    COUNT(*)                                          AS transactions,
    COUNT(DISTINCT category)                          AS categories_sold,
    MIN(sale_date)                                    AS first_sale,
    MAX(sale_date)                                    AS last_sale,
    ROUND(AVG(unit_price * quantity), 2)              AS avg_ticket,
    ROUND(AVG(rating), 2)                             AS avg_rating
FROM walmart
GROUP BY YEAR(sale_date)
ORDER BY sale_year;

-- Check the result
SELECT
    COUNT(*)                     AS clean_rows,
    MIN(sale_date)               AS first_sale,
    MAX(sale_date)               AS last_sale,
    COUNT(DISTINCT branch)       AS branches,
    COUNT(DISTINCT city)         AS cities,
    COUNT(DISTINCT category)     AS categories
FROM walmart;
