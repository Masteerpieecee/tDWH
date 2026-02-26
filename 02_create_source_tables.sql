-- 02_create_source_tables.sql

USE test_dwh;
GO

-- Таблица-источник клиентов: klienti
IF OBJECT_ID(N'dbo.klienti', N'U') IS NOT NULL
    DROP TABLE dbo.klienti;
GO

CREATE TABLE dbo.klienti
(
    customer_id        INT              NOT NULL PRIMARY KEY,         -- Идентификатор клиента в источнике
    subname            NVARCHAR(100)    NOT NULL,                     -- Фамилия
    name               NVARCHAR(100)    NOT NULL,                     -- Имя (и при необходимости отчество)
    phone_number       NVARCHAR(20)     NULL,                         -- Телефон
    city               NVARCHAR(100)    NULL,                         -- Город
    registrated_date   DATE             NOT NULL                      -- Дата регистрации клиента
);
GO

-- Таблица-источник товаров: tovari
IF OBJECT_ID(N'dbo.tovari', N'U') IS NOT NULL
    DROP TABLE dbo.tovari;
GO

CREATE TABLE dbo.tovari
(
    product_id     INT              NOT NULL PRIMARY KEY,            -- Идентификатор товара в источнике
    name           NVARCHAR(200)    NOT NULL,                        -- Наименование товара
    description    NVARCHAR(1000)   NULL,                            -- Описание товара
    price          DECIMAL(18, 2)   NOT NULL,                        -- Цена товара
    weight         DECIMAL(18, 3)   NULL,                            -- Вес (кг или граммы в пересчете на кг)
    created_at     DATETIME2(0)     NOT NULL                         -- Дата и время создания записи
);
GO

-- Таблица-источник заказов: zakazi
IF OBJECT_ID(N'dbo.zakazi', N'U') IS NOT NULL
    DROP TABLE dbo.zakazi;
GO

CREATE TABLE dbo.zakazi
(
    order_id      INT              NOT NULL PRIMARY KEY,             -- Идентификатор заказа в источнике
    customer_id   INT              NOT NULL,                         -- Ссылка на klienti.customer_id
    product_id    INT              NOT NULL,                         -- Ссылка на tovari.product_id
    quantity      INT              NOT NULL,                         -- Количество товара в заказе
    order_dt      DATETIME2(0)     NOT NULL,                         -- Дата и время оформления заказа
    amount        DECIMAL(18, 2)   NOT NULL,                         -- Сумма по заказу (можно контролировать как price*quantity)
    status        NVARCHAR(20)     NOT NULL,                         -- Статус заказа (например: 'NEW', 'PAID', 'CANCELLED')
    created_at    DATETIME2(0)     NOT NULL,                         -- Дата создания записи
    updated_at    DATETIME2(0)     NOT NULL                          -- Дата последнего обновления записи
);
GO

-- Внешние ключи для наглядности
ALTER TABLE dbo.zakazi
ADD CONSTRAINT FK_zakazi_klienti
    FOREIGN KEY (customer_id) REFERENCES dbo.klienti(customer_id);

ALTER TABLE dbo.zakazi
ADD CONSTRAINT FK_zakazi_tovari
    FOREIGN KEY (product_id) REFERENCES dbo.tovari(product_id);
GO
