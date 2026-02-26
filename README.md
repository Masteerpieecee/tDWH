Проект содержит полный цикл: создание схемы БД, загрузка тестовых данных, процедуры инкрементальной загрузки и витрину топ-товаров по городам.

## Структура репозитория

- 01_create_database.sql - создание базы данных test_dwh.
- 02_create_source_tables.sql - таблицы-источники:
  - klienti (клиенты),
  - tovari (товары),
  - zakazi (заказы).
- 03_create_dwh_tables.sql - DWH-таблицы:
  - customer,
  - products,
  - orders.
- 04_insert_test_data.sql (+ доп. скрипты) - генерация тестовых данных (≈50 клиентов, ≈20+ товаров, >100 заказов).
- 05_load_procedures.sql - процедуры загрузки данных в DWH:
  - fn_parse_weight_from_description - парсинг веса из описания товара,
  - sp_load_customer,
  - sp_load_products`,
  - sp_load_orders.
- 06_mart_top_products.sql - витрина mart_top_products_by_city и процедура sp_build_mart_top_products_by_city.

## Как развернуть

1. Развернуть локальный SQL Server и SSMS.
2. Выполнить скрипты по порядку:
   1. 01_create_database.sql
   2. 02_create_source_tables.sql
   3. 03_create_dwh_tables.sql
   4. 04_insert_test_data.sql 
   5. 05_load_procedures.sql
   6. 06_mart_top_products.sql
3. Загрузить данные в DWH:

USE test_dwh;

EXEC dbo.sp_load_customer;
EXEC dbo.sp_load_products;
EXEC dbo.sp_load_orders;

Витрина - топ-5 товаров в каждом городе по количеству продаж, с суммой продаж.

EXEC dbo.sp_build_mart_top_products_by_city;

SELECT *
FROM dbo.mart_top_products_by_city
ORDER BY city, rank_in_city;

Справочник статусов:

order_status.sql

Примеры тестовых запросов

1. Топ-5 товаров по каждому городу (из витрины)

SELECT city,
       rank_in_city,
       product_name,
       total_quantity,
       total_amount
FROM dbo.mart_top_products_by_city
ORDER BY city, rank_in_city;

2. Продажи по одному городу и одному товару (через DWH-таблицы)

DECLARE @city NVARCHAR(100) = N'Москва';
DECLARE @product_name NVARCHAR(200) = N'Чудо клубничный йогурт';

SELECT
    c.city,
    p.name AS product_name,
    SUM(o.quantity) AS total_quantity,
    SUM(o.amount)   AS total_amount
FROM dbo.orders   o
JOIN dbo.customer c ON c.customer_id = o.customer_id
JOIN dbo.products p ON p.product_id = o.product_id
WHERE c.city = @city
  AND p.name = @product_name
GROUP BY
    c.city,
    p.name;

3. Проверка корректности парсинга веса

SELECT
    product_id,
    name,
    description,
    weight
FROM dbo.products
ORDER BY product_id;
