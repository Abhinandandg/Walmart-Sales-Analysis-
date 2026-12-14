-- =====================================================================
-- 03. Feature engineering: revenue, profit, time of day, day, month
-- =====================================================================
USE walmart_db;
SET SQL_SAFE_UPDATES = 0;   -- MySQL Workbench blocks UPDATE without a key filter otherwise

ALTER TABLE walmart
    ADD COLUMN total_amount DECIMAL(12, 2),
    ADD COLUMN profit       DECIMAL(12, 2),
    ADD COLUMN time_of_day  VARCHAR(10),
    ADD COLUMN sale_hour    TINYINT,
    ADD COLUMN day_name     VARCHAR(10),
    ADD COLUMN is_weekend   TINYINT,
    ADD COLUMN month_name   VARCHAR(10),
    ADD COLUMN sale_year    SMALLINT;

UPDATE walmart
SET total_amount = unit_price * quantity,
    profit       = unit_price * quantity * profit_margin,
    time_of_day  = CASE
                       WHEN sale_time <  '12:00:00' THEN 'Morning'
                       WHEN sale_time <  '17:00:00' THEN 'Afternoon'
                       ELSE 'Evening'
                   END,
    sale_hour    = HOUR(sale_time),
    day_name     = DAYNAME(sale_date),
    is_weekend   = CASE WHEN DAYOFWEEK(sale_date) IN (1, 7) THEN 1 ELSE 0 END,
    month_name   = MONTHNAME(sale_date),
    sale_year    = YEAR(sale_date);

SET SQL_SAFE_UPDATES = 1;

SELECT invoice_id, sale_date, sale_time, time_of_day, day_name, is_weekend, month_name, total_amount, profit
FROM walmart
LIMIT 5;
