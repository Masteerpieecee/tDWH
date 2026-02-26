USE test_dwh;
GO

/* 1. Создаём справочник статусов (если его ещё нет) */

IF OBJECT_ID(N'dbo.order_status', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.order_status
    (
        status_code NVARCHAR(20)  NOT NULL PRIMARY KEY,
        status_name NVARCHAR(100) NOT NULL
    );

    INSERT INTO dbo.order_status (status_code, status_name)
    VALUES
    (N'NEW',       N'Новый'),
    (N'PAID',      N'Оплачен'),
    (N'CANCELLED', N'Отменён');
END;
GO

/* 2. Проверяем, что колонка в zakazi действительно называется status */

SELECT TOP 1 *
FROM dbo.zakazi;
GO

/* 3. Создаём внешний ключ, если его ещё нет */

IF OBJECT_ID(N'FK_zakazi_order_status', N'F') IS NULL
BEGIN
    ALTER TABLE dbo.zakazi
    ADD CONSTRAINT FK_zakazi_order_status
        FOREIGN KEY (status) REFERENCES dbo.order_status(status_code);
END;
GO

