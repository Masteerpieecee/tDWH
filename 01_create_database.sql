-- 01_create_database.sql

-- Создаём базу данных для тестового задания
IF DB_ID(N'test_dwh') IS NULL
BEGIN
    CREATE DATABASE test_dwh;
END;
GO

-- Переключаемся на созданную базу
USE test_dwh;
GO
