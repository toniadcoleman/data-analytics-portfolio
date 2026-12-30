-- =============================================================================
-- 00_create_schema_and_load.sql   (MySQL 8.0 / MySQL Workbench 8.0 CE)
-- WHAT: creates the database and loads the raw CSV exports as STAGING tables,
--       every column as text, exactly as they arrived. No cleaning here.
-- WHY text first? "Landing" raw data untouched is a standard data-engineering
--   pattern. If the database guessed types on import, a messy column (three
--   date formats, discounts like "0.75" and "15%") could be silently
--   mangled and you would never know. Every change from here on happens in a
--   visible SQL statement you can read, review and re-run (an audit trail).
-- BEFORE YOU RUN (one-time setup, details in the Workbench guide):
--   1) Folder path: ALREADY SET to  C:/StopShop_Baldwin_Project2TDC/data/raw/  (your project folder).
--      Only change it if you put the project somewhere else. Use FORWARD slashes.
--   2) In your Workbench connection: Edit Connection > Advanced > "Others"
--      add   OPT_LOCAL_INFILE=1
--   3) Run once as an admin user:   SET GLOBAL local_infile = 1;
-- NOTE: the extra column  rid  is an auto-number (row id) so that later
--   ROW_NUMBER() de-duplication can say "keep the FIRST copy" - raw tables
--   have no natural order otherwise (SQLite had a hidden rowid; MySQL does not).
-- =============================================================================
DROP DATABASE IF EXISTS stopshop_baldwin;
CREATE DATABASE stopshop_baldwin CHARACTER SET utf8mb4;
USE stopshop_baldwin;

CREATE TABLE raw_stores (
  rid INT AUTO_INCREMENT PRIMARY KEY,
  StoreNumber VARCHAR(50), StoreName VARCHAR(200), Address VARCHAR(200), City VARCHAR(100),
  State VARCHAR(50), ZIP VARCHAR(20), Latitude VARCHAR(30), Longitude VARCHAR(30));

CREATE TABLE raw_products (
  rid INT AUTO_INCREMENT PRIMARY KEY,
  ProductID VARCHAR(20), ProductName VARCHAR(200), Department VARCHAR(100), SubCategory VARCHAR(100),
  BrandType VARCHAR(50), UnitOfMeasure VARCHAR(20), ListPrice VARCHAR(30), UnitCost VARCHAR(30),
  LastUpdated VARCHAR(30));

CREATE TABLE raw_customers (
  rid INT AUTO_INCREMENT PRIMARY KEY,
  CustomerID VARCHAR(20), HomeTown VARCHAR(100), HouseholdSize VARCHAR(10), SignupDate VARCHAR(30));

CREATE TABLE raw_orders (
  rid INT AUTO_INCREMENT PRIMARY KEY,
  OrderID VARCHAR(20), StoreNumber VARCHAR(20), CustomerID VARCHAR(20), OrderDate VARCHAR(30),
  OrderTime VARCHAR(30), Channel VARCHAR(30), PaymentType VARCHAR(30));

CREATE TABLE raw_order_items (
  rid INT AUTO_INCREMENT PRIMARY KEY,
  OrderItemID VARCHAR(20), OrderID VARCHAR(20), ProductID VARCHAR(20), Quantity VARCHAR(20),
  UnitPriceAtSale VARCHAR(30), UnitCostAtSale VARCHAR(30), Discount VARCHAR(30));

CREATE TABLE raw_market_context (
  rid INT AUTO_INCREMENT PRIMARY KEY,
  Source VARCHAR(100), Metric VARCHAR(300), Period VARCHAR(60), Value VARCHAR(30), Unit VARCHAR(100),
  SourceURL VARCHAR(500));

-- ---- load the CSVs (edit the path!) -----------------------------------------
LOAD DATA LOCAL INFILE 'C:/StopShop_Baldwin_Project2TDC/data/raw/raw_stores.csv' INTO TABLE raw_stores
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (StoreNumber, StoreName, Address, City, State, ZIP, Latitude, Longitude);

LOAD DATA LOCAL INFILE 'C:/StopShop_Baldwin_Project2TDC/data/raw/raw_products.csv' INTO TABLE raw_products
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (ProductID, ProductName, Department, SubCategory, BrandType, UnitOfMeasure, ListPrice, UnitCost, LastUpdated);

LOAD DATA LOCAL INFILE 'C:/StopShop_Baldwin_Project2TDC/data/raw/raw_customers.csv' INTO TABLE raw_customers
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (CustomerID, HomeTown, HouseholdSize, SignupDate);

LOAD DATA LOCAL INFILE 'C:/StopShop_Baldwin_Project2TDC/data/raw/raw_orders.csv' INTO TABLE raw_orders
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (OrderID, StoreNumber, CustomerID, OrderDate, OrderTime, Channel, PaymentType);

LOAD DATA LOCAL INFILE 'C:/StopShop_Baldwin_Project2TDC/data/raw/raw_order_items.csv' INTO TABLE raw_order_items
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (OrderItemID, OrderID, ProductID, Quantity, UnitPriceAtSale, UnitCostAtSale, Discount);

LOAD DATA LOCAL INFILE 'C:/StopShop_Baldwin_Project2TDC/data/raw/raw_market_context.csv' INTO TABLE raw_market_context
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (Source, Metric, Period, Value, Unit, SourceURL);

-- ---- first check: do the row counts match what the generator wrote? ----------
-- Expected: stores 5 | products 169 | customers 6120 | orders 56639 | items 385064 | context 23
SELECT 'raw_stores' AS tbl, COUNT(*) AS row_count FROM raw_stores
UNION ALL SELECT 'raw_products',  COUNT(*) FROM raw_products
UNION ALL SELECT 'raw_customers', COUNT(*) FROM raw_customers
UNION ALL SELECT 'raw_orders',    COUNT(*) FROM raw_orders
UNION ALL SELECT 'raw_order_items', COUNT(*) FROM raw_order_items
UNION ALL SELECT 'raw_market_context', COUNT(*) FROM raw_market_context;
