/*
===============================================================================
LAYER: Bronze -> Silver
PURPOSE: Data Quality (DQ) Investigation and Data Cleaning Experiments
===============================================================================
DESCRIPTION:
    This file is a whiteboard for understanding and testing the data quality
    of tables in the Data Warehouse.

    For each table, the workflow is:
        1. Explore the data and understand its columns.
        2. Identify data quality issues.
        3. Test and validate possible solutions.
        4. Apply cleaning and transformation rules.
        5. Compare the final preview with the Silver loading logic.

    This file is experimental. Data quality checks are diagnostic queries;
    they do not modify the Bronze source tables. The final transformation
    previews are intended to help validate the rules used by silver.load_silver.

TABLES COVERED:
    - bronze.crm_cust_info
    - bronze.crm_prd_info

WARNING:
    Run this file in the intended database. The temporary View created for
    customer deduplication is dropped after its use. The final section contains
    the Silver load procedure definition from the project for reference.
===============================================================================
*/

SET NOCOUNT ON;

PRINT '===============================================================================';
PRINT ' WHITEBOARD: DATA QUALITY INVESTIGATION';
PRINT '===============================================================================';


/*
===============================================================================
SECTION 1: bronze.crm_cust_info
PURPOSE: Investigate customer data quality.
===============================================================================
*/

PRINT '===============================================================================';
PRINT ' TABLE: bronze.crm_cust_info';
PRINT '===============================================================================';


/*-----------------------------------------------------------------------------
1.1 cst_id: NULL CHECK
-----------------------------------------------------------------------------*/
PRINT '--- cst_id: NULL CHECK ---';

SELECT *
FROM bronze.crm_cust_info
WHERE cst_id IS NULL;


/*-----------------------------------------------------------------------------
1.2 cst_id: DUPLICATE CHECK
-----------------------------------------------------------------------------*/
PRINT '--- cst_id: DUPLICATE CHECK ---';

SELECT
    cst_id,
    COUNT(*) AS duplicate_count
FROM bronze.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1;


/*-----------------------------------------------------------------------------
1.3 cst_id: DEDUPLICATION EXPERIMENT
Keep the latest record per non-NULL customer ID.
-----------------------------------------------------------------------------*/
GO

CREATE OR ALTER VIEW silver.crm_cst_info_temp
AS
SELECT *
FROM
(
    SELECT
        *,
        ROW_NUMBER() OVER
        (
            PARTITION BY cst_id
            ORDER BY cst_create_date DESC
        ) AS flag_last
    FROM bronze.crm_cust_info
    WHERE cst_id IS NOT NULL
) AS T
WHERE flag_last = 1;
GO

PRINT '--- cst_id: TEMPORARY VIEW PREVIEW ---';

SELECT *
FROM silver.crm_cst_info_temp;


/*-----------------------------------------------------------------------------
1.4 cst_key: EXPECTED FORMAT CHECK
Expected format in this project: 'AW000' + cst_id.
-----------------------------------------------------------------------------*/
PRINT '--- cst_key: FORMAT CHECK ---';

SELECT *
FROM silver.crm_cst_info_temp
WHERE cst_key IS NULL
   OR cst_key <> CONCAT('AW000', cst_id);


/*-----------------------------------------------------------------------------
1.5 cst_firstname: LEADING/TRAILING WHITESPACE CHECK
-----------------------------------------------------------------------------*/
PRINT '--- cst_firstname: WHITESPACE CHECK ---';

SELECT *
FROM silver.crm_cst_info_temp
WHERE cst_firstname <> TRIM(cst_firstname);


/*-----------------------------------------------------------------------------
1.6 cst_lastname: LEADING/TRAILING WHITESPACE CHECK
-----------------------------------------------------------------------------*/
PRINT '--- cst_lastname: WHITESPACE CHECK ---';

SELECT *
FROM silver.crm_cst_info_temp
WHERE cst_lastname <> TRIM(cst_lastname);


/*-----------------------------------------------------------------------------
1.7 cst_marital_status: VALUE DISTRIBUTION
-----------------------------------------------------------------------------*/
PRINT '--- cst_marital_status: VALUE DISTRIBUTION ---';

SELECT
    cst_marital_status,
    COUNT(*) AS value_count
FROM silver.crm_cst_info_temp
GROUP BY cst_marital_status
ORDER BY value_count DESC;


/*-----------------------------------------------------------------------------
1.8 cst_gndr: VALUE DISTRIBUTION
-----------------------------------------------------------------------------*/
PRINT '--- cst_gndr: VALUE DISTRIBUTION ---';

SELECT
    cst_gndr,
    COUNT(*) AS value_count
FROM silver.crm_cst_info_temp
GROUP BY cst_gndr
ORDER BY value_count DESC;


/*-----------------------------------------------------------------------------
1.9 cst_create_date: DATE RANGE
-----------------------------------------------------------------------------*/
PRINT '--- cst_create_date: DATE RANGE ---';

SELECT
    MIN(cst_create_date) AS oldest_date,
    MAX(cst_create_date) AS newest_date
FROM bronze.crm_cust_info;


/*
NOTE:
If cst_create_date is DATE/DATETIME, the format is a display concern rather
than a data-quality defect. Style 23 displays the value as YYYY-MM-DD.
*/
PRINT '--- cst_create_date: DISPLAY AS YYYY-MM-DD ---';

SELECT
    cst_id,
    CONVERT(VARCHAR(10), cst_create_date, 23) AS formatted_create_date
FROM silver.crm_cst_info_temp;


/*-----------------------------------------------------------------------------
1.10 CUSTOMER CLEANING / TRANSFORMATION PREVIEW
This previews the rules used in the Silver load. It does not insert data.
-----------------------------------------------------------------------------*/
PRINT '--- CLEANED CUSTOMER DATA PREVIEW ---';

SELECT
    cst_id,
    cst_key,
    TRIM(cst_firstname) AS cst_firstname,
    TRIM(cst_lastname) AS cst_lastname,
    CASE
        WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
        WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
        ELSE 'n/a'
    END AS cst_marital_status,
    CASE
        WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
        WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
        ELSE 'n/a'
    END AS cst_gndr,
    cst_create_date
FROM silver.crm_cst_info_temp;


/*-----------------------------------------------------------------------------
1.11 DROP TEMPORARY VIEW
Uncomment/run this after finishing customer experiments if the View is no
longer needed. It is dropped here to keep the whiteboard self-contained.
-----------------------------------------------------------------------------*/
DROP VIEW IF EXISTS silver.crm_cst_info_temp;


/*
===============================================================================
SECTION 2: bronze.crm_prd_info
PURPOSE: Investigate product data quality.
===============================================================================
*/

PRINT '===============================================================================';
PRINT ' TABLE: bronze.crm_prd_info';
PRINT '===============================================================================';


/*-----------------------------------------------------------------------------
2.1 prd_id: NULL CHECK
-----------------------------------------------------------------------------*/
PRINT '--- prd_id: NULL CHECK ---';

SELECT *
FROM bronze.crm_prd_info
WHERE prd_id IS NULL;


/*-----------------------------------------------------------------------------
2.2 prd_id: DUPLICATE CHECK
-----------------------------------------------------------------------------*/
PRINT '--- prd_id: DUPLICATE CHECK ---';

SELECT
    prd_id,
    COUNT(*) AS duplicate_count
FROM bronze.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1;


/*-----------------------------------------------------------------------------
2.3 prd_key: NULL / WHITESPACE CHECK
-----------------------------------------------------------------------------*/
PRINT '--- prd_key: NULL / WHITESPACE CHECK ---';

SELECT *
FROM bronze.crm_prd_info
WHERE prd_key IS NULL
   OR prd_key <> TRIM(prd_key);


/*-----------------------------------------------------------------------------
2.4 prd_key: DUPLICATE CHECK
-----------------------------------------------------------------------------*/
PRINT '--- prd_key: DUPLICATE CHECK ---';

SELECT
    prd_key,
    COUNT(*) AS duplicate_count
FROM bronze.crm_prd_info
GROUP BY prd_key
HAVING COUNT(*) > 1;


/*-----------------------------------------------------------------------------
2.5 prd_key: RETURN ALL ROWS WITH DUPLICATED KEYS
-----------------------------------------------------------------------------*/
PRINT '--- prd_key: ROWS WITH DUPLICATED KEYS ---';

SELECT P.*
FROM bronze.crm_prd_info AS P
WHERE P.prd_key IN
(
    SELECT prd_key
    FROM bronze.crm_prd_info
    GROUP BY prd_key
    HAVING COUNT(*) > 1
);


/*-----------------------------------------------------------------------------
2.6 prd_cost: NULL / NON-POSITIVE VALUE CHECK
-----------------------------------------------------------------------------*/
PRINT '--- prd_cost: NULL / NON-POSITIVE VALUE CHECK ---';

SELECT *
FROM bronze.crm_prd_info
WHERE prd_cost IS NULL
   OR prd_cost <= 0;


/*-----------------------------------------------------------------------------
2.7 prd_line: VALUE DISTRIBUTION
-----------------------------------------------------------------------------*/
PRINT '--- prd_line: VALUE DISTRIBUTION ---';

SELECT
    prd_line,
    COUNT(*) AS value_count
FROM bronze.crm_prd_info
GROUP BY prd_line
ORDER BY value_count DESC;


/*-----------------------------------------------------------------------------
2.8 prd_nm: NULL / WHITESPACE CHECK
-----------------------------------------------------------------------------*/
PRINT '--- prd_nm: NULL / WHITESPACE CHECK ---';

SELECT *
FROM bronze.crm_prd_info
WHERE prd_nm IS NULL
   OR prd_nm <> TRIM(prd_nm);


/*-----------------------------------------------------------------------------
2.9 prd_start_dt / prd_end_dt: DATE RANGE AND VALIDITY
-----------------------------------------------------------------------------*/
PRINT '--- PRODUCT DATE RANGE ---';

SELECT
    MIN(prd_start_dt) AS earliest_start_date,
    MAX(prd_start_dt) AS latest_start_date,
    MIN(prd_end_dt) AS earliest_end_date,
    MAX(prd_end_dt) AS latest_end_date
FROM bronze.crm_prd_info;

PRINT '--- PRODUCT DATE ORDER CHECK ---';

SELECT *
FROM bronze.crm_prd_info
WHERE prd_start_dt IS NOT NULL
  AND prd_end_dt IS NOT NULL
  AND prd_end_dt < prd_start_dt;


/*-----------------------------------------------------------------------------
2.10 PRODUCT CLEANING / TRANSFORMATION PREVIEW
These are the same transformation rules currently used in silver.load_silver.
Review the business rules before changing the production procedure.
-----------------------------------------------------------------------------*/
PRINT '--- CLEANED PRODUCT DATA PREVIEW ---';

SELECT
    prd_id,
    REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
    SUBSTRING(prd_key, 7, LEN(prd_key)) AS prd_key,
    prd_nm,
    ISNULL(prd_cost, 0) AS prd_cost,
    CASE
        WHEN UPPER(TRIM(prd_line)) = 'M' THEN 'Mountain'
        WHEN UPPER(TRIM(prd_line)) = 'R' THEN 'Road'
        WHEN UPPER(TRIM(prd_line)) = 'S' THEN 'Other Sales'
        WHEN UPPER(TRIM(prd_line)) = 'T' THEN 'Touring'
        ELSE 'n/a'
    END AS prd_line,
    CAST(prd_start_dt AS DATE) AS prd_start_dt,
    CAST
    (
        LEAD(prd_start_dt) OVER
        (
            PARTITION BY prd_key
            ORDER BY prd_start_dt
        ) - 1 AS DATE
    ) AS prd_end_dt
FROM bronze.crm_prd_info;


/*
===============================================================================
SECTION 3: SILVER LOAD PROCEDURE REFERENCE
PURPOSE: Define the repeatable Bronze -> Silver ETL load.
NOTE:
    This section preserves the loading logic from the supplied script.
    The DQ whiteboard checks above are diagnostic; they do not automatically
    update silver.load_silver. Keep the procedure in the project's dedicated
    stored-procedure script in normal project organization.
===============================================================================
*/

PRINT '--- CREATING PROCEDURE: silver.load_silver ---';
GO

CREATE OR ALTER PROCEDURE silver.load_silver
AS
BEGIN
    DECLARE
        @start_time DATETIME,
        @end_time DATETIME,
        @batch_start_time DATETIME,
        @batch_end_time DATETIME;

    BEGIN TRY
        SET @batch_start_time = GETDATE();

        PRINT '================================================';
        PRINT 'Loading Silver Layer';
        PRINT '================================================';

        PRINT '------------------------------------------------';
        PRINT 'Loading CRM Tables';
        PRINT '------------------------------------------------';

        /* Load silver.crm_cust_info */
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: silver.crm_cust_info';
        TRUNCATE TABLE silver.crm_cust_info;

        PRINT '>> Inserting Data Into: silver.crm_cust_info';

        INSERT INTO silver.crm_cust_info
        (
            cst_id,
            cst_key,
            cst_firstname,
            cst_lastname,
            cst_marital_status,
            cst_gndr,
            cst_create_date
        )
        SELECT
            cst_id,
            cst_key,
            TRIM(cst_firstname) AS cst_firstname,
            TRIM(cst_lastname) AS cst_lastname,
            CASE
                WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
                WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
                ELSE 'n/a'
            END AS cst_marital_status,
            CASE
                WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
                WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
                ELSE 'n/a'
            END AS cst_gndr,
            cst_create_date
        FROM
        (
            SELECT
                *,
                ROW_NUMBER() OVER
                (
                    PARTITION BY cst_id
                    ORDER BY cst_create_date DESC
                ) AS flag_last
            FROM bronze.crm_cust_info
            WHERE cst_id IS NOT NULL
        ) AS T
        WHERE flag_last = 1;

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: '
            + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20))
            + ' seconds';
        PRINT '>> -------------';


        /* Load silver.crm_prd_info */
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: silver.crm_prd_info';
        TRUNCATE TABLE silver.crm_prd_info;

        PRINT '>> Inserting Data Into: silver.crm_prd_info';

        INSERT INTO silver.crm_prd_info
        (
            prd_id,
            cat_id,
            prd_key,
            prd_nm,
            prd_cost,
            prd_line,
            prd_start_dt,
            prd_end_dt
        )
        SELECT
            prd_id,
            REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
            SUBSTRING(prd_key, 7, LEN(prd_key)) AS prd_key,
            prd_nm,
            ISNULL(prd_cost, 0) AS prd_cost,
            CASE
                WHEN UPPER(TRIM(prd_line)) = 'M' THEN 'Mountain'
                WHEN UPPER(TRIM(prd_line)) = 'R' THEN 'Road'
                WHEN UPPER(TRIM(prd_line)) = 'S' THEN 'Other Sales'
                WHEN UPPER(TRIM(prd_line)) = 'T' THEN 'Touring'
                ELSE 'n/a'
            END AS prd_line,
            CAST(prd_start_dt AS DATE) AS prd_start_dt,
            CAST
            (
                LEAD(prd_start_dt) OVER
                (
                    PARTITION BY prd_key
                    ORDER BY prd_start_dt
                ) - 1 AS DATE
            ) AS prd_end_dt
        FROM bronze.crm_prd_info;

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: '
            + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20))
            + ' seconds';
        PRINT '>> -------------';


        /* Load silver.crm_sales_details */
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: silver.crm_sales_details';
        TRUNCATE TABLE silver.crm_sales_details;

        PRINT '>> Inserting Data Into: silver.crm_sales_details';

        INSERT INTO silver.crm_sales_details
        (
            sls_ord_num,
            sls_prd_key,
            sls_cust_id,
            sls_order_dt,
            sls_ship_dt,
            sls_due_dt,
            sls_sales,
            sls_quantity,
            sls_price
        )
        SELECT
            sls_ord_num,
            sls_prd_key,
            sls_cust_id,
            CASE
                WHEN sls_order_dt = 0 OR LEN(sls_order_dt) != 8 THEN NULL
                ELSE CAST(CAST(sls_order_dt AS VARCHAR(8)) AS DATE)
            END AS sls_order_dt,
            CASE
                WHEN sls_ship_dt = 0 OR LEN(sls_ship_dt) != 8 THEN NULL
                ELSE CAST(CAST(sls_ship_dt AS VARCHAR(8)) AS DATE)
            END AS sls_ship_dt,
            CASE
                WHEN sls_due_dt = 0 OR LEN(sls_due_dt) != 8 THEN NULL
                ELSE CAST(CAST(sls_due_dt AS VARCHAR(8)) AS DATE)
            END AS sls_due_dt,
            CASE
                WHEN sls_sales IS NULL
                  OR sls_sales <= 0
                  OR sls_sales <> sls_quantity * ABS(sls_price)
                    THEN sls_quantity * ABS(sls_price)
                ELSE sls_sales
            END AS sls_sales,
            sls_quantity,
            CASE
                WHEN sls_price IS NULL OR sls_price <= 0
                    THEN sls_sales / NULLIF(sls_quantity, 0)
                ELSE sls_price
            END AS sls_price
        FROM bronze.crm_sales_details;

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: '
            + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20))
            + ' seconds';
        PRINT '>> -------------';


        PRINT '------------------------------------------------';
        PRINT 'Loading ERP Tables';
        PRINT '------------------------------------------------';

        /* Load silver.erp_cust_az12 */
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: silver.erp_cust_az12';
        TRUNCATE TABLE silver.erp_cust_az12;

        PRINT '>> Inserting Data Into: silver.erp_cust_az12';

        INSERT INTO silver.erp_cust_az12
        (
            cid,
            bdate,
            gen
        )
        SELECT
            CASE
                WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
                ELSE cid
            END AS cid,
            CASE
                WHEN bdate > GETDATE() THEN NULL
                ELSE bdate
            END AS bdate,
            CASE
                WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
                WHEN UPPER(TRIM(gen)) IN ('M', 'MALE') THEN 'Male'
                ELSE 'n/a'
            END AS gen
        FROM bronze.erp_cust_az12;

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: '
            + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20))
            + ' seconds';
        PRINT '>> -------------';


        /* Load silver.erp_loc_a101 */
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: silver.erp_loc_a101';
        TRUNCATE TABLE silver.erp_loc_a101;

        PRINT '>> Inserting Data Into: silver.erp_loc_a101';

        INSERT INTO silver.erp_loc_a101
        (
            cid,
            cntry
        )
        SELECT
            REPLACE(cid, '-', '') AS cid,
            CASE
                WHEN TRIM(cntry) = 'DE' THEN 'Germany'
                WHEN TRIM(cntry) IN ('US', 'USA') THEN 'United States'
                WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
                ELSE TRIM(cntry)
            END AS cntry
        FROM bronze.erp_loc_a101;

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: '
            + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20))
            + ' seconds';
        PRINT '>> -------------';


        /* Load silver.erp_px_cat_g1v2 */
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: silver.erp_px_cat_g1v2';
        TRUNCATE TABLE silver.erp_px_cat_g1v2;

        PRINT '>> Inserting Data Into: silver.erp_px_cat_g1v2';

        INSERT INTO silver.erp_px_cat_g1v2
        (
            id,
            cat,
            subcat,
            maintenance
        )
        SELECT
            id,
            cat,
            subcat,
            maintenance
        FROM bronze.erp_px_cat_g1v2;

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: '
            + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20))
            + ' seconds';
        PRINT '>> -------------';


        SET @batch_end_time = GETDATE();

        PRINT '==========================================';
        PRINT 'Loading Silver Layer is Completed';
        PRINT '   - Total Load Duration: '
            + CAST(DATEDIFF(SECOND, @batch_start_time, @batch_end_time) AS NVARCHAR(20))
            + ' seconds';
        PRINT '==========================================';

    END TRY
    BEGIN CATCH
        PRINT '==========================================';
        PRINT 'ERROR OCCURRED DURING LOADING SILVER LAYER';
        PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Number: ' + CAST(ERROR_NUMBER() AS NVARCHAR(20));
        PRINT 'Error State: ' + CAST(ERROR_STATE() AS NVARCHAR(20));
        PRINT '==========================================';

        THROW;
    END CATCH;
END;
GO

PRINT '===============================================================================';
PRINT ' WHITEBOARD SCRIPT FINISHED';
PRINT '===============================================================================';
