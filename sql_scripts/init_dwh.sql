/*
=============================================================
Create Database and Schemas
=============================================================
Script Purpose:
    This script creates a new database named 'DWH_Medallion'.
    If the database already exists, it is dropped and recreated.
    It also creates three schemas: 'bronze', 'silver', and 'gold'.

WARNING:
    Running this script will permanently delete the existing
    DWH_Medallion database and all its data.
    Ensure you have proper backups before proceeding.
=============================================================
*/

USE master;
GO

-- Check if DWH_Medallion already exists
IF EXISTS (
    SELECT 1
    FROM sys.databases
    WHERE name = 'DWH_Medallion'
)
BEGIN
    PRINT '>> DWH_Medallion already exists. Dropping the database...';

    ALTER DATABASE DWH_Medallion
    SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

    DROP DATABASE DWH_Medallion;

    PRINT '>> DWH_Medallion has been dropped successfully.';
END;
GO

-- Create the Data Warehouse database
CREATE DATABASE DWH_Medallion;
GO

PRINT '>> DWH_Medallion database created successfully.';
GO

-- Switch to the Data Warehouse database
USE DWH_Medallion;
GO

-- Create schemas for the Medallion architecture
CREATE SCHEMA bronze;
GO

CREATE SCHEMA silver;
GO

CREATE SCHEMA gold;
GO

PRINT '>> Bronze, Silver, and Gold schemas created successfully.';


