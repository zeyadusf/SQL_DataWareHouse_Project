# SQL Data Warehouse Project

A modern data warehouse built on SQL Server, using the Medallion Architecture (Bronze → Silver → Gold) to consolidate ERP and CRM sales data into a clean, analytics-ready model.

![SQL Server](https://img.shields.io/badge/SQL%20Server-CC2927?style=flat&logo=microsoftsqlserver&logoColor=white)

---

## 📖 Overview

- **Sources:** CRM & ERP data, provided as CSV files.
- **Goal:** Cleanse, integrate, and model the data into a single warehouse for analytical reporting.
- **Scope:** Latest snapshot only (no historization).
- **Database:** `DWH_Medallion`

---

## 🏅 What is the Medallion Architecture?

The Medallion Architecture is a way to organize data in a warehouse into **layers**, where each layer is cleaner than the one before it. Instead of loading raw data and transforming it in one big step, the work is split into three stages named after medals: **Bronze**, **Silver**, and **Gold**.

The main benefit is that each layer has one clear job. If a report looks wrong, you can inspect the Silver layer to find the problem. If the Silver logic is buggy, you can rebuild it from Bronze without pulling data from the source systems again.

### 🥉 Bronze: Raw Data

**Purpose:** Load the data exactly as it arrives from the source, with no changes.

In this project, the Bronze tables match the CSV columns, and `bronze.load_bronze` uses `BULK INSERT` to fill them. There is no trimming, converting, or deleting.

Why keep the bad data? For example, `sls_sales` in `sales_details.csv` may not equal `sls_quantity × sls_price`. If you fixed that during loading, you could never see the original value again. Bronze is the untouched copy you can always go back to.

### 🥈 Silver: Cleansed Data

**Purpose:** Clean, standardize, and integrate the data so it is ready for analysis. Silver does not yet define the shape of the final reports.

Silver fixes the Bronze data in these ways:

- **Deduplication:** A customer may appear twice in `cust_info`. The latest record per `cst_id` is kept using `ROW_NUMBER`.
- **Standardization:** Marital status codes `M` and `S` become `Married` and `Single`. In the ERP data, `DE` becomes `Germany`.
- **Type fixing:** Dates in `sales_details` are stored as integers like `20101229`. They are converted to `DATE`, and invalid values (zero or not 8 digits long) become `NULL`.
- **Derived columns:** `cat_id` is extracted from the first 5 characters of `prd_key`, and `prd_end_dt` is calculated from the next product's start date.
- **Integration:** CRM and ERP are joined on a shared key after their formats are aligned, such as removing the `NAS` prefix from customer IDs.

### 🥇 Gold: Business-Ready Data

**Purpose:** Present the data in a form that is easy to use for BI and analysis, usually as a **Star Schema**.

The Gold layer contains:

- **Dimensions** (descriptive data): `dim_customers` and `dim_products` hold names, locations, and categories, each with a surrogate key.
- **Fact** (events and measures): `fact_sales` holds sales amounts, quantities, and dates, linked to the dimensions by keys.

Business rules are applied here. For example, CRM is the primary source for gender and ERP is the fallback, and `dim_products` includes only current products.

In this project, the Gold layer is built from **views**. It does not store new data. It computes the shape at query time.

### Example: One Value Through All Layers

A customer with gender `M` in the CRM file:

1. **Bronze:** The value stays `M`.
2. **Silver:** It is converted to `Male`.
3. **Gold:** `dim_customers.gender` returns `Male`, which is what dashboards display.

### Summary

| Layer | Purpose | Output |
|---|---|---|
| 🥉 Bronze | Preserve the original data | Raw tables matching the CSV files |
| 🥈 Silver | Clean and standardize | Clean, integrated tables |
| 🥇 Gold | Prepare for analysis | Star schema ready for reporting |

---

## 🏗️ Architecture

![High-level architecture](docs/high-level-architecture.png)

| Layer | Purpose |
|---|---|
| 🥉 Bronze | Raw data as loaded from source CSV files (tables, no transformations) |
| 🥈 Silver | Cleansed, standardized, and integrated data (tables) |
| 🥇 Gold | Business-ready star schema (views) for reporting |

---

## 📂 Structure

```
datasource/
  ├── source_crm/   → cust_info.csv, prd_info.csv, sales_details.csv
  └── source_erp/   → CUST_AZ12.csv, LOC_A101.csv, PX_CAT_G1V2.csv
docs/               → Architecture diagram
sql_scripts/
  ├── init_dwh.sql                → Creates DB & schemas
  ├── bronze/
  │   ├── DDL.sql                 → Raw table DDL
  │   └── proc_load_bronze.sql    → Load procedure (bronze.load_bronze)
  ├── silver/
  │   ├── DDL.sql                 → Cleansed table DDL
  │   ├── Proc_load_silver.sql    → Cleansing + load procedure (silver.load_silver)
  │   └── DWH_dq_whiteboard.sql   → Data quality investigation
  └── gold/
      └── DDL_Views.sql           → Star schema views
```

---

## ⭐ Gold Layer (Star Schema)

- `gold.dim_customers`: customer details (ID, name, country, gender, birthdate)
- `gold.dim_products`: product details (ID, name, category, subcategory, cost, line). Current products only.
- `gold.fact_sales`: sales transactions (order number, keys, dates, sales, quantity, price)

---

## 🚀 Getting Started

1. Clone the repo: `git clone https://github.com/zeyadusf/SQL_DataWareHouse_Project`
2. Run `sql_scripts/init_dwh.sql` to create the database & schemas.
   > ⚠️ This drops `DWH_Medallion` if it already exists.
3. Run the bronze, then silver, then gold scripts in order:
   - `sql_scripts/bronze/DDL.sql`, then `sql_scripts/bronze/proc_load_bronze.sql`, then `EXEC bronze.load_bronze;`
   - `sql_scripts/silver/DDL.sql`, then `sql_scripts/silver/Proc_load_silver.sql`, then `EXEC silver.load_silver;`
   - `sql_scripts/gold/DDL_Views.sql`
4. Query the gold views, e.g. `SELECT * FROM gold.fact_sales;`

> ⚠️ Update the file paths in `sql_scripts/bronze/proc_load_bronze.sql` to match your local `datasource` folder before running. They are currently set to a local Windows path. Also, `BULK INSERT` reads files from the SQL Server machine.
