USE test_dwh;
GO

IF OBJECT_ID(N'dbo.fn_parse_weight_from_description', N'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_parse_weight_from_description;
GO

CREATE FUNCTION dbo.fn_parse_weight_from_description
(
    @description NVARCHAR(1000)
)
RETURNS DECIMAL(18,3)
AS
BEGIN
    DECLARE @result DECIMAL(18,3) = NULL;

    IF @description IS NULL
        RETURN NULL;

    DECLARE @desc_lower NVARCHAR(1000) = LOWER(@description);

    -- Позиции единиц измерения
    DECLARE @pos_g  INT = CHARINDEX(N' г',  @desc_lower);
    DECLARE @pos_kg INT = CHARINDEX(N' кг', @desc_lower);
    DECLARE @pos_ml INT = CHARINDEX(N' мл', @desc_lower);
    DECLARE @pos_l  INT = CHARINDEX(N' л',  @desc_lower);

    -- Вспомогательные переменные
    DECLARE @start INT;
    DECLARE @len   INT;
    DECLARE @num_str NVARCHAR(50);

    -- 1) граммы -> кг
    IF @pos_g > 0
    BEGIN
        SET @start = @pos_g - 1;
        WHILE @start > 0 AND SUBSTRING(@desc_lower, @start, 1) LIKE N'[0-9]'
        BEGIN
            SET @start = @start - 1;
        END;
        SET @start = @start + 1;
        SET @len = @pos_g - @start;
        SET @num_str = SUBSTRING(@desc_lower, @start, @len);

        IF ISNUMERIC(@num_str) = 1
            SET @result = TRY_CONVERT(DECIMAL(18,3), @num_str) / 1000.0; -- г -> кг

        RETURN @result;
    END;

    -- 2) килограммы -> кг
    IF @pos_kg > 0
    BEGIN
        SET @start = @pos_kg - 1;
        WHILE @start > 0 AND SUBSTRING(@desc_lower, @start, 1) LIKE N'[0-9]'
        BEGIN
            SET @start = @start - 1;
        END;
        SET @start = @start + 1;
        SET @len = @pos_kg - @start;
        SET @num_str = SUBSTRING(@desc_lower, @start, @len);

        IF ISNUMERIC(@num_str) = 1
            SET @result = TRY_CONVERT(DECIMAL(18,3), @num_str); -- кг как есть

        RETURN @result;
    END;

    -- 3) миллилитры -> литры -> кг (условно)
    IF @pos_ml > 0
    BEGIN
        SET @start = @pos_ml - 1;
        WHILE @start > 0 AND SUBSTRING(@desc_lower, @start, 1) LIKE N'[0-9]'
        BEGIN
            SET @start = @start - 1;
        END;
        SET @start = @start + 1;
        SET @len = @pos_ml - @start;
        SET @num_str = SUBSTRING(@desc_lower, @start, @len);

        IF ISNUMERIC(@num_str) = 1
            SET @result = TRY_CONVERT(DECIMAL(18,3), @num_str) / 1000.0; -- мл -> л(кг)

        RETURN @result;
    END;

    -- 4) литры -> кг (условно)
    IF @pos_l > 0
    BEGIN
        SET @start = @pos_l - 1;
        WHILE @start > 0 AND SUBSTRING(@desc_lower, @start, 1) LIKE N'[0-9]'
        BEGIN
            SET @start = @start - 1;
        END;
        SET @start = @start + 1;
        SET @len = @pos_l - @start;
        SET @num_str = SUBSTRING(@desc_lower, @start, @len);

        IF ISNUMERIC(@num_str) = 1
            SET @result = TRY_CONVERT(DECIMAL(18,3), @num_str); -- л как кг

        RETURN @result;
    END;

    RETURN @result;
END;
GO


/* Загрузка клиентов В DWH (customer) */

IF OBJECT_ID(N'dbo.sp_load_customer', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_load_customer;
GO

CREATE PROCEDURE dbo.sp_load_customer
AS
BEGIN
    SET NOCOUNT ON;

    /*
       Инкрементальная логика:
       - если customer_id ещё нет в DWH -> INSERT
       - если есть -> UPDATE полей + dwh_updated_at
    */

    MERGE dbo.customer AS tgt
    USING
    (
        SELECT
            k.customer_id,
            k.subname,
            k.name,
            k.phone_number,
            k.city,
            k.registrated_date
        FROM dbo.klienti k
    ) AS src
    ON tgt.customer_id = src.customer_id
    WHEN MATCHED THEN
        UPDATE SET
            tgt.subname          = src.subname,
            tgt.name             = src.name,
            tgt.phone_number     = src.phone_number,
            tgt.city             = src.city,
            tgt.registrated_date = src.registrated_date,
            tgt.dwh_updated_at   = SYSUTCDATETIME()
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (customer_id, subname, name, phone_number, city, registrated_date, dwh_created_at, dwh_updated_at)
        VALUES (src.customer_id, src.subname, src.name, src.phone_number, src.city, src.registrated_date,
                SYSUTCDATETIME(), SYSUTCDATETIME());
END;
GO

/* Загрузка товаров в DWH (products) + парсинг веса */

IF OBJECT_ID(N'dbo.sp_load_products', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_load_products;
GO

CREATE PROCEDURE dbo.sp_load_products
AS
BEGIN
    SET NOCOUNT ON;

    MERGE dbo.products AS tgt
    USING
    (
        SELECT
            t.product_id,
            t.name,
            t.description,
            t.price,
            t.created_at,
            dbo.fn_parse_weight_from_description(t.description) AS parsed_weight
        FROM dbo.tovari t
    ) AS src
    ON tgt.product_id = src.product_id
    WHEN MATCHED THEN
        UPDATE SET
            tgt.name          = src.name,
            tgt.description   = src.description,
            tgt.price         = src.price,
            tgt.weight        = src.parsed_weight,
            tgt.created_at    = src.created_at,
            tgt.dwh_updated_at = SYSUTCDATETIME()
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (product_id, name, description, price, weight, created_at, dwh_created_at, dwh_updated_at)
        VALUES (src.product_id, src.name, src.description, src.price, src.parsed_weight, src.created_at,
                SYSUTCDATETIME(), SYSUTCDATETIME());
END;
GO

/* Загрузка заказов в DWH (orders) */

IF OBJECT_ID(N'dbo.sp_load_orders', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_load_orders;
GO

CREATE PROCEDURE dbo.sp_load_orders
AS
BEGIN
    SET NOCOUNT ON;

    /*
       Здесь тоже инкремент:
       - если order_id новый -> INSERT
       - если уже есть -> UPDATE полей, в т.ч. статуса и суммы
    */

    MERGE dbo.orders AS tgt
    USING
    (
        SELECT
            z.order_id,
            z.customer_id,
            z.product_id,
            z.quantity,
            z.order_dt,
            z.amount,
            z.status,
            z.created_at,
            z.updated_at,
            c.dwh_customer_id,
            p.dwh_product_id
        FROM dbo.zakazi z
        LEFT JOIN dbo.customer c
            ON c.customer_id = z.customer_id
        LEFT JOIN dbo.products p
            ON p.product_id = z.product_id
    ) AS src
    ON tgt.order_id = src.order_id
    WHEN MATCHED THEN
        UPDATE SET
            tgt.customer_id     = src.customer_id,
            tgt.product_id      = src.product_id,
            tgt.dwh_customer_id = src.dwh_customer_id,
            tgt.dwh_product_id  = src.dwh_product_id,
            tgt.quantity        = src.quantity,
            tgt.order_dt        = src.order_dt,
            tgt.amount          = src.amount,
            tgt.status          = src.status,
            tgt.created_at      = src.created_at,
            tgt.updated_at      = src.updated_at,
            tgt.dwh_updated_at  = SYSUTCDATETIME()
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (order_id, customer_id, product_id, dwh_customer_id, dwh_product_id,
                quantity, order_dt, amount, status, created_at, updated_at,
                dwh_created_at, dwh_updated_at)
        VALUES (src.order_id, src.customer_id, src.product_id, src.dwh_customer_id, src.dwh_product_id,
                src.quantity, src.order_dt, src.amount, src.status, src.created_at, src.updated_at,
                SYSUTCDATETIME(), SYSUTCDATETIME());
END;
GO
