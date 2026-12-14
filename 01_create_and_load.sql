-- =====================================================================
-- 01. Create the database and load the raw CSV
-- Dataset: Walmart 10K Sales (Kaggle: najir0123/walmart-10k-sales-datasets)
-- =====================================================================

CREATE DATABASE IF NOT EXISTS walmart_db;
USE walmart_db;

-- Raw table: every column is text so the load never fails on messy values
-- (prices are stored like "$74.69", dates like "05/01/19").
DROP TABLE IF EXISTS walmart_raw;
CREATE TABLE walmart_raw (
    invoice_id      VARCHAR(20),
    branch          VARCHAR(20),
    city            VARCHAR(50),
    category        VARCHAR(50),
    unit_price      VARCHAR(20),
    quantity        VARCHAR(20),
    sale_date       VARCHAR(20),
    sale_time       VARCHAR(20),
    payment_method  VARCHAR(20),
    rating          VARCHAR(10),
    profit_margin   VARCHAR(10)
);

-- Option A (MySQL Workbench): right-click walmart_raw > Table Data Import Wizard > Walmart.csv
-- Option B (command line): run the statement below.
--   MySQL needs local_infile enabled:  SET GLOBAL local_infile = 1;
--   and the client started with:       mysql --local-infile=1
LOAD DATA LOCAL INFILE 'data/Walmart.csv'
INTO TABLE walmart_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

SELECT COUNT(*) AS raw_rows FROM walmart_raw;
