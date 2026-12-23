-- Exercises XP, Database Concepts #2 | Ilan Sarbac
-- Exercise 2: DVD Rental (PostgreSQL, dvdrental database)
-- Run exercise 1 first: question 3 uses the customer_review table.

-- 1. Change the language of some films
UPDATE film
SET language_id = (SELECT language_id FROM language WHERE name = 'French')
WHERE film_id IN (1, 2, 3);

SELECT f.film_id, f.title, l.name AS language
FROM film f
JOIN language l ON l.language_id = f.language_id
WHERE f.film_id IN (1, 2, 3);

-- 2. Foreign keys of the customer table
SELECT conname AS constraint_name, pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE conrelid = 'customer'::regclass AND contype = 'f';
-- There is one foreign key: address_id, which references the address table.
-- The address must therefore exist BEFORE the customer is inserted, otherwise PostgreSQL
-- refuses the INSERT. store_id has no foreign key in this database, so an incorrect
-- store number would be accepted: it has to be checked by the user.

-- 3. Drop the customer_review table
DROP TABLE customer_review;
-- This is an easy step: no other table references customer_review.
-- Its data is lost for good, however, so its content should be checked first.
-- Dropping new_film before it would have been refused, because customer_review references it.

-- 4. Rentals not returned yet
SELECT COUNT(*) AS outstanding_rentals
FROM rental
WHERE return_date IS NULL;
-- 183 rentals

-- 5. The 30 most expensive movies that are outstanding
-- "Expensive" is understood as the cost of replacing the DVD. DISTINCT avoids showing
-- the same film twice when several copies are rented.
SELECT DISTINCT f.film_id, f.title, f.replacement_cost
FROM rental r
JOIN inventory i ON i.inventory_id = r.inventory_id
JOIN film f      ON f.film_id = i.film_id
WHERE r.return_date IS NULL
ORDER BY f.replacement_cost DESC, f.title
LIMIT 30;

-- 6. The 4 movies of my friend

-- Film 1: about a sumo wrestler, with Penelope Monroe
SELECT f.title, f.description
FROM film f
JOIN film_actor fa ON fa.film_id = f.film_id
JOIN actor a       ON a.actor_id = fa.actor_id
WHERE f.description ILIKE '%sumo wrestler%'
  AND a.first_name = 'Penelope' AND a.last_name = 'Monroe';
-- Park Citizen

-- Film 2: a documentary of less than 1 hour, rated R
SELECT f.title, f.length, f.rating
FROM film f
JOIN film_category fc ON fc.film_id = f.film_id
JOIN category c       ON c.category_id = fc.category_id
WHERE c.name = 'Documentary' AND f.length < 60 AND f.rating = 'R';
-- Cupboard Sinners

-- Film 3: rented by Matthew Mahan for more than 4.00, returned between July 28 and August 1, 2005
-- "< August 2" includes the whole day of August 1
SELECT f.title, p.amount, r.return_date
FROM customer c
JOIN rental r    ON r.customer_id = c.customer_id
JOIN payment p   ON p.rental_id = r.rental_id
JOIN inventory i ON i.inventory_id = r.inventory_id
JOIN film f      ON f.film_id = i.film_id
WHERE c.first_name = 'Matthew' AND c.last_name = 'Mahan'
  AND p.amount > 4
  AND r.return_date >= '2005-07-28' AND r.return_date < '2005-08-02';
-- Two films match: Sugar Wonka and Kissing Dolls. My friend has to choose.

-- Film 4: also watched by Matthew Mahan, "boat" in the title or description,
-- and expensive to replace
SELECT f.title, f.description, f.replacement_cost
FROM customer c
JOIN rental r    ON r.customer_id = c.customer_id
JOIN inventory i ON i.inventory_id = r.inventory_id
JOIN film f      ON f.film_id = i.film_id
WHERE c.first_name = 'Matthew' AND c.last_name = 'Mahan'
  AND (f.title ILIKE '%boat%' OR f.description ILIKE '%boat%')
ORDER BY f.replacement_cost DESC
LIMIT 1;
-- Stone Fire (19.99)
