-- 06_mart_top_products.sql

USE test_dwh;
GO

/* Таблица витрины топ-товаров по городам */

IF OBJECT_ID(N'dbo.mart_top_products_by_city', N'U') IS NOT NULL
    DROP TABLE dbo.mart_top_products_by_city;
GO

CREATE TABLE dbo.mart_top_products_by_city
(
    city              NVARCHAR(100)   NOT NULL,
    product_id        INT             NOT NULL,
    product_name      NVARCHAR(200)   NOT NULL,
    total_quantity    INT             NOT NULL,
    total_amount      DECIMAL(18, 2)  NOT NULL,
    rank_in_city      INT             NOT NULL,  -- место в топе внутри города
    calc_dt           DATETIME2(0)    NOT NULL   -- когда витрина пересчитана
);
GO

CREATE INDEX IX_mart_top_products_city
    ON dbo.mart_top_products_by_city(city, rank_in_city);
GO

/* Процедура пересчёта витрины */

IF OBJECT_ID(N'dbo.sp_build_mart_top_products_by_city', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_build_mart_top_products_by_city;
GO

CREATE PROCEDURE dbo.sp_build_mart_top_products_by_city
AS
BEGIN
    SET NOCOUNT ON;

    -- Пересчитываем витрину с нуля
    DELETE FROM dbo.mart_top_products_by_city;

    ;WITH agg AS
    (
        SELECT
            c.city,
            p.product_id,
            p.name AS product_name,
            SUM(o.quantity)       AS total_quantity,
            SUM(o.amount)         AS total_amount
        FROM dbo.orders   o
        JOIN dbo.customer c ON c.customer_id = o.customer_id
        JOIN dbo.products p ON p.product_id = o.product_id
        GROUP BY
            c.city,
            p.product_id,
            p.name
    ),
    ranked AS
    (
        SELECT
            city,
            product_id,
            product_name,
            total_quantity,
            total_amount,
            ROW_NUMBER() OVER (
                PARTITION BY city
                ORDER BY total_quantity DESC, total_amount DESC, product_id
            ) AS rn
        FROM agg
    )
    INSERT INTO dbo.mart_top_products_by_city
    (
        city,
        product_id,
        product_name,
        total_quantity,
        total_amount,
        rank_in_city,
        calc_dt
    )
    SELECT
        city,
        product_id,
        product_name,
        total_quantity,
        total_amount,
        rn AS rank_in_city,
        SYSUTCDATETIME() AS calc_dt
    FROM ranked
    WHERE rn <= 5;
END;
GO

/* Пример использования:
EXEC dbo.sp_build_mart_top_products_by_city;

SELECT * 
FROM dbo.mart_top_products_by_city
ORDER BY city, rank_in_city;
*/
