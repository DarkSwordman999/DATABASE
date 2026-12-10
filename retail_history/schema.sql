CREATE SCHEMA IF NOT EXISTS sales_retail;

CREATE TABLE IF NOT EXISTS sales_retail.sales (
    "Transaction Date" date NOT NULL,
    "Sales Type" text NOT NULL,
    "Is Return" boolean NOT NULL,
    "Reason of Return" text,
    "Supplier" text NOT NULL,
    "Product No" text NOT NULL,
    "Product Description" text NOT NULL,
    "Product Division" text NOT NULL,
    "Product Category" text NOT NULL,
    "Product Subcategory" text NOT NULL,
    "Product Segment" text NOT NULL,
    "Store" text NOT NULL,
    "Sales Channel" text NOT NULL,
    "Qty Sold" numeric(18, 4) NOT NULL,
    "Sales Amount" numeric(18, 4) NOT NULL,
    "Cogs" numeric(18, 4) NOT NULL,
    "Number of Transactions" integer NOT NULL CHECK ("Number of Transactions" > 0)
);

CREATE TABLE IF NOT EXISTS sales_retail.inventory (
    "Start Date" date NOT NULL,
    "End Date" date NOT NULL CHECK ("End Date" >= "Start Date"),
    "Stock Status" text NOT NULL,
    "Supplier" text NOT NULL,
    "Product No" text NOT NULL,
    "Product Description" text NOT NULL,
    "Product Division" text NOT NULL,
    "Product Category" text NOT NULL,
    "Product Subcategory" text NOT NULL,
    "Product Segment" text NOT NULL,
    "Store" text NOT NULL,
    "Store Type" text NOT NULL,
    "Sales Channel" text NOT NULL,
    "Qty on hand" integer NOT NULL,
    "Stocks Selling Amount" numeric(18, 4) NOT NULL,
    "Cost of Stocks" numeric(18, 4) NOT NULL,
    "Stock Unit Selling Price" numeric(18, 4) NOT NULL,
    "Stock Unit Cost Price" numeric(18, 4) NOT NULL
);

CREATE INDEX IF NOT EXISTS sales_store_product_date_idx
    ON sales_retail.sales ("Store", "Product No", "Transaction Date");

CREATE INDEX IF NOT EXISTS inventory_store_product_start_idx
    ON sales_retail.inventory ("Store", "Product No", "Start Date");
