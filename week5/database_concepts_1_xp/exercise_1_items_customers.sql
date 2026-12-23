-- Exercises XP, Database Concepts #1 | Ilan Sarbac
-- Exercise 1: items and customers (database: public)

-- 1. All items, ordered by price (lowest to highest)
SELECT * FROM items ORDER BY price;

-- 2. Items with a price of 80 or more, highest price first
SELECT * FROM items WHERE price >= 80 ORDER BY price DESC;

-- 3. First 3 customers in alphabetical order of first name, without the primary key
SELECT first_name, last_name FROM customers ORDER BY first_name LIMIT 3;

-- 4. All last names, in reverse alphabetical order
SELECT last_name FROM customers ORDER BY last_name DESC;
