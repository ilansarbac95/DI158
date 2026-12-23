-- Exercises XP, Database Concepts #1 | Ilan Sarbac
-- Exercise 2: dvdrental database (PostgreSQL)

-- 1. All the columns of the customer table
SELECT * FROM customer;

-- 2. Full names, using an alias
SELECT first_name || ' ' || last_name AS full_name FROM customer;

-- 3. Account creation dates, without duplicates
SELECT DISTINCT create_date FROM customer;

-- 4. All customer details, in descending order of first name
SELECT * FROM customer ORDER BY first_name DESC;

-- 5. Films ordered by rental rate
SELECT film_id, title, description, release_year, rental_rate
FROM film
ORDER BY rental_rate;

-- 6. Address and phone number of the customers living in the Texas district
SELECT c.first_name, c.last_name, a.address, a.phone
FROM customer c
JOIN address a ON a.address_id = c.address_id
WHERE a.district = 'Texas';

-- 7. Films number 15 and 150
SELECT * FROM film WHERE film_id IN (15, 150);

-- 8. Is my favorite movie in the database? (ILIKE ignores upper and lower case)
SELECT film_id, title, description, length, rental_rate
FROM film
WHERE title ILIKE 'The Matrix';
-- No row: it is not in the database.

-- 9. Movies starting with the first two letters of my favorite movie
SELECT film_id, title, description, length, rental_rate
FROM film
WHERE title ILIKE 'th%';

-- 10. The 10 cheapest movies
-- 341 films share the lowest rate (0.99), so film_id is added to always get the same 10.
SELECT film_id, title, rental_rate
FROM film
ORDER BY rental_rate, film_id
LIMIT 10;

-- 11. The next 10 cheapest movies
SELECT film_id, title, rental_rate
FROM film
ORDER BY rental_rate, film_id
OFFSET 10 LIMIT 10;

-- 11 bis (bonus). The same result without LIMIT, using a rank
SELECT film_id, title, rental_rate
FROM (
    SELECT film_id, title, rental_rate,
           ROW_NUMBER() OVER (ORDER BY rental_rate, film_id) AS position
    FROM film
) AS ranked
WHERE position BETWEEN 11 AND 20
ORDER BY position;

-- 12. Payments made by each customer, ordered by customer id
SELECT c.customer_id, c.first_name, c.last_name, p.amount, p.payment_date
FROM customer c
JOIN payment p ON p.customer_id = c.customer_id
ORDER BY c.customer_id, p.payment_date;

-- 13. Movies that are not in the inventory
SELECT f.film_id, f.title
FROM film f
LEFT JOIN inventory i ON i.film_id = f.film_id
WHERE i.inventory_id IS NULL
ORDER BY f.title;

-- 14. Which city is in which country
SELECT ci.city, co.country
FROM city ci
JOIN country co ON co.country_id = ci.country_id
ORDER BY co.country, ci.city;

-- 15 (bonus). Payments ordered by the staff member who made the sale
SELECT p.staff_id, c.customer_id, c.first_name, c.last_name, p.amount, p.payment_date
FROM payment p
JOIN customer c ON c.customer_id = p.customer_id
ORDER BY p.staff_id, p.payment_date;
