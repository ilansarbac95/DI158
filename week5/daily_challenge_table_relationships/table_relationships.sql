-- Daily challenge: Tables Relationships (PostgreSQL)

DROP TABLE IF EXISTS library, student, book, customer_profile, customer CASCADE;

-- =====================================================================
-- PART I: ONE TO ONE (customer - customer_profile)
-- =====================================================================
CREATE TABLE customer (
    id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL
);

-- UNIQUE on customer_id makes the relationship one to one:
-- a customer cannot have two profiles
CREATE TABLE customer_profile (
    id SERIAL PRIMARY KEY,
    isLoggedIn BOOLEAN NOT NULL DEFAULT FALSE,
    customer_id INTEGER NOT NULL UNIQUE REFERENCES customer (id) ON DELETE CASCADE
);

INSERT INTO customer (first_name, last_name) VALUES
    ('John', 'Doe'),
    ('Jerome', 'Lalu'),
    ('Lea', 'Rive');

INSERT INTO customer_profile (isLoggedIn, customer_id) VALUES
    (TRUE, (SELECT id FROM customer WHERE first_name = 'John' AND last_name = 'Doe')),
    (FALSE, (SELECT id FROM customer WHERE first_name = 'Jerome' AND last_name = 'Lalu'));

-- 1. First name of the logged in customers (INNER JOIN)
SELECT c.first_name
FROM customer c
INNER JOIN customer_profile p ON p.customer_id = c.id
WHERE p.isLoggedIn;
-- Result:
--    first_name
--   ------------
--    John

-- 2. All the customers, even those without a profile (LEFT JOIN)
SELECT c.first_name, p.isLoggedIn
FROM customer c
LEFT JOIN customer_profile p ON p.customer_id = c.id
ORDER BY c.id;
-- Result:
--    first_name | isloggedin
--   ------------+------------
--    John       | t
--    Jerome     | f
--    Lea        |

-- 3. Number of customers that are not logged in
-- Lea has no profile, so she is not logged in either: IS NOT TRUE counts
-- both FALSE and NULL. (With "= FALSE", the result would be 1.)
SELECT COUNT(*) AS customers_not_logged_in
FROM customer c
LEFT JOIN customer_profile p ON p.customer_id = c.id
WHERE p.isLoggedIn IS NOT TRUE;
-- Result:
--    customers_not_logged_in
--   -------------------------
--                          2


-- =====================================================================
-- PART II: MANY TO MANY (book - student, with the junction table library)
-- =====================================================================
CREATE TABLE book (
    book_id SERIAL PRIMARY KEY,
    title VARCHAR(100) NOT NULL,
    author VARCHAR(100) NOT NULL
);

INSERT INTO book (title, author) VALUES
    ('Alice In Wonderland', 'Lewis Carroll'),
    ('Harry Potter', 'J.K Rowling'),
    ('To kill a mockingbird', 'Harper Lee');

-- The CHECK constraint refuses an age bigger than 15
CREATE TABLE student (
    student_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    age INTEGER CHECK (age <= 15)
);

INSERT INTO student (name, age) VALUES
    ('John', 12),
    ('Lera', 11),
    ('Patrick', 10),
    ('Bob', 14);

CREATE TABLE library (
    book_fk_id INTEGER REFERENCES book (book_id) ON DELETE CASCADE ON UPDATE CASCADE,
    student_fk_id INTEGER REFERENCES student (student_id) ON DELETE CASCADE ON UPDATE CASCADE,
    borrowed_date DATE,
    PRIMARY KEY (book_fk_id, student_fk_id)
);

INSERT INTO library (book_fk_id, student_fk_id, borrowed_date) VALUES
    ((SELECT book_id FROM book WHERE title = 'Alice In Wonderland'),
     (SELECT student_id FROM student WHERE name = 'John'), '2022-02-15'),
    ((SELECT book_id FROM book WHERE title = 'To kill a mockingbird'),
     (SELECT student_id FROM student WHERE name = 'Bob'), '2021-03-03'),
    ((SELECT book_id FROM book WHERE title = 'Alice In Wonderland'),
     (SELECT student_id FROM student WHERE name = 'Lera'), '2021-05-23'),
    ((SELECT book_id FROM book WHERE title = 'Harry Potter'),
     (SELECT student_id FROM student WHERE name = 'Bob'), '2021-08-12');

-- 1. All the columns of the junction table
SELECT * FROM library;
-- Result:
--    book_fk_id | student_fk_id | borrowed_date
--   ------------+---------------+---------------
--             1 |             1 | 2022-02-15
--             3 |             4 | 2021-03-03
--             1 |             2 | 2021-05-23
--             2 |             4 | 2021-08-12

-- 2. Name of the student and title of the borrowed books
SELECT s.name, b.title
FROM library l
JOIN student s ON s.student_id = l.student_fk_id
JOIN book b ON b.book_id = l.book_fk_id
ORDER BY s.name, b.title;
-- Result:
--    name |         title
--   ------+-----------------------
--    Bob  | Harry Potter
--    Bob  | To kill a mockingbird
--    John | Alice In Wonderland
--    Lera | Alice In Wonderland

-- 3. Average age of the children who borrowed Alice In Wonderland
SELECT ROUND(AVG(s.age), 1) AS average_age
FROM library l
JOIN student s ON s.student_id = l.student_fk_id
JOIN book b ON b.book_id = l.book_fk_id
WHERE b.title = 'Alice In Wonderland';
-- Result:
--    average_age
--   -------------
--           11.5

-- 4. Delete a student: what happens in the junction table?
DELETE FROM student WHERE name = 'Bob';

SELECT * FROM library;
-- Result:
--    book_fk_id | student_fk_id | borrowed_date
--   ------------+---------------+---------------
--             1 |             1 | 2022-02-15
--             1 |             2 | 2021-05-23

-- Answer: the two loans of Bob disappeared from the table library, although
-- they were not deleted explicitly. This is the effect of ON DELETE CASCADE.
-- Without it, PostgreSQL would refuse to delete Bob, because the junction
-- table would refer to a student who no longer exists.
