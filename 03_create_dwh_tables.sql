-- 03_create_dwh_tables.sql

USE test_dwh;
GO

/* 
   DWH-таблица клиентов: customer
   - dwh_customer_id: суррогатный ключ (IDENTITY)
   - customer_id: бизнес-ключ из источника klienti
*/

IF OBJECT_ID(N'dbo.customer', N'U') IS NOT NULL
    DROP TABLE dbo.customer;
GO

CREATE TABLE dbo.customer
(
    dwh_customer_id   INT             NOT NULL IDENTITY(1,1) PRIMARY KEY,  -- суррогатный ключ
    customer_id       INT             NOT NULL,                             -- ключ из источника
    subname           NVARCHAR(100)   NOT NULL,
    name              NVARCHAR(100)   NOT NULL,
    phone_number      NVARCHAR(20)    NULL,
    city              NVARCHAR(100)   NULL,
    registrated_date  DATE            NOT NULL,
    dwh_created_at    DATETIME2(0)    NOT NULL DEFAULT SYSUTCDATETIME(),   -- когда запись попала в DWH
    dwh_updated_at    DATETIME2(0)    NOT NULL DEFAULT SYSUTCDATETIME()    -- когда запись обновлена в DWH
);
GO

CREATE UNIQUE INDEX IX_customer_business_key
    ON dbo.customer(customer_id);
GO

/*
   DWH-таблица товаров: products
   - dwh_product_id: суррогатный ключ
   - product_id: бизнес-ключ из источника tovari
*/

IF OBJECT_ID(N'dbo.products', N'U') IS NOT NULL
    DROP TABLE dbo.products;
GO

CREATE TABLE dbo.products
(
    dwh_product_id   INT              NOT NULL IDENTITY(1,1) PRIMARY KEY,
    product_id       INT              NOT NULL,
    name             NVARCHAR(200)    NOT NULL,
    description      NVARCHAR(1000)   NULL,
    price            DECIMAL(18, 2)   NOT NULL,
    weight           DECIMAL(18, 3)   NULL,                   -- будем заполнять из description
    created_at       DATETIME2(0)     NOT NULL,               -- из источника
    dwh_created_at   DATETIME2(0)     NOT NULL DEFAULT SYSUTCDATETIME(),
    dwh_updated_at   DATETIME2(0)     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

CREATE UNIQUE INDEX IX_products_business_key
    ON dbo.products(product_id);
GO

/*
   DWH-таблица заказов: orders
   - dwh_order_id: суррогатный ключ
   - order_id: бизнес-ключ из источника zakazi
   - dwh_customer_id / dwh_product_id: ссылки на DWH-таблицы (можем использовать или customer_id/product_id)
*/

IF OBJECT_ID(N'dbo.orders', N'U') IS NOT NULL
    DROP TABLE dbo.orders;
GO

CREATE TABLE dbo.orders
(
    dwh_order_id      INT              NOT NULL IDENTITY(1,1) PRIMARY KEY,
    order_id          INT              NOT NULL,                          -- ключ из источника
    dwh_customer_id   INT              NULL,                              -- ссылка на customer.dwh_customer_id 
    dwh_product_id    INT              NULL,                              -- ссылка на products.dwh_product_id
    customer_id       INT              NOT NULL,                          -- дублируем бизнес-ключи 
    product_id        INT              NOT NULL,
    quantity          INT              NOT NULL,
    order_dt          DATETIME2(0)     NOT NULL,
    amount            DECIMAL(18, 2)   NOT NULL,
    status            NVARCHAR(20)     NOT NULL,
    created_at        DATETIME2(0)     NOT NULL,
    updated_at        DATETIME2(0)     NOT NULL,
    dwh_created_at    DATETIME2(0)     NOT NULL DEFAULT SYSUTCDATETIME(),
    dwh_updated_at    DATETIME2(0)     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

CREATE UNIQUE INDEX IX_orders_business_key
    ON dbo.orders(order_id);
GO

-- Внешние ключи на DWH-таблицы
ALTER TABLE dbo.orders
ADD CONSTRAINT FK_orders_customer
    FOREIGN KEY (dwh_customer_id) REFERENCES dbo.customer(dwh_customer_id);

ALTER TABLE dbo.orders
ADD CONSTRAINT FK_orders_products
    FOREIGN KEY (dwh_product_id) REFERENCES dbo.products(dwh_product_id);
GO
