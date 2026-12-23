-- Exercises XP, Database Concepts #2 | Ilan Sarbac
-- Exercise 1: DVD Rental (PostgreSQL, dvdrental database)

-- 1. All the languages
SELECT * FROM language;

-- 2. Films joined with their language
SELECT f.title, f.description, l.name AS language
FROM film f
JOIN language l ON l.language_id = f.language_id;

-- 3. All languages, even those without any film
SELECT f.title, f.description, l.name AS language
FROM language l
LEFT JOIN film f ON f.language_id = l.language_id;

-- 4. New table new_film
-- (the DROP lines make it possible to run this file several times)
DROP TABLE IF EXISTS customer_review;
DROP TABLE IF EXISTS new_film;

CREATE TABLE new_film (
    id   SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL
);

INSERT INTO new_film (name)
VALUES ('Inception'), ('The Matrix'), ('Amelie');

-- 5. New table customer_review
-- ON DELETE CASCADE deletes the reviews of a film when this film is deleted
CREATE TABLE customer_review (
    review_id   SERIAL PRIMARY KEY,
    film_id     INTEGER NOT NULL REFERENCES new_film (id) ON DELETE CASCADE,
    language_id INTEGER NOT NULL REFERENCES language (language_id),
    title       VARCHAR(255) NOT NULL,
    score       SMALLINT NOT NULL CHECK (score BETWEEN 1 AND 10),
    review_text TEXT,
    last_update TIMESTAMP NOT NULL DEFAULT NOW()
);

-- 6. Two reviews. The ids are found by name, so they are always valid.
INSERT INTO customer_review (film_id, language_id, title, score, review_text)
VALUES
    ((SELECT id FROM new_film WHERE name = 'Inception'),
     (SELECT language_id FROM language WHERE name = 'English'),
     'Brilliant', 9, 'A clever story that deserves a second viewing.'),
    ((SELECT id FROM new_film WHERE name = 'Amelie'),
     (SELECT language_id FROM language WHERE name = 'French'),
     'Plein de charme', 8, 'Un film poetique et colore.');

SELECT r.review_id, f.name AS film, l.name AS language, r.title, r.score
FROM customer_review r
JOIN new_film f ON f.id = r.film_id
JOIN language l ON l.language_id = r.language_id;

-- 7. Delete a film that has a review
DELETE FROM new_film WHERE name = 'Inception';

SELECT * FROM customer_review;
-- Its review was deleted automatically, thanks to ON DELETE CASCADE.
-- Only the review of Amelie remains.
