-- Tables of the previous lesson, needed for exercise 1 (skip if they already exist)
CREATE TABLE IF NOT EXISTS items (
    item_id   SERIAL PRIMARY KEY,
    item_name VARCHAR(50) NOT NULL,
    price     NUMERIC(8, 2) NOT NULL
);

CREATE TABLE IF NOT EXISTS customers (
    customer_id SERIAL PRIMARY KEY,
    first_name  VARCHAR(50) NOT NULL,
    last_name   VARCHAR(50) NOT NULL
);

INSERT INTO items (item_name, price)
VALUES ('Small Desk', 100), ('Large Desk', 300), ('Fan', 80);

INSERT INTO customers (first_name, last_name)
VALUES ('Greg', 'Jones'), ('Sandra', 'Jones'), ('Scott', 'Scott'),
       ('Trevor', 'Green'), ('Melanie', 'Johnson');
