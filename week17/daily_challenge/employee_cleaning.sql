-- Daily challenge: Cleaning and Transforming Employee Record Data (PostgreSQL)
-- The original table employees is kept unchanged. The corrections are made in
-- the table employees_clean.

DROP TABLE IF EXISTS employees_clean, employees;

CREATE TABLE employees (
    employee_id INT PRIMARY KEY,
    employee_name VARCHAR(50),
    salary DECIMAL(10, 2),
    hire_date VARCHAR(20),
    department VARCHAR(50)
);

INSERT INTO employees (employee_id, employee_name, salary, hire_date, department) VALUES
(1, 'Amy West', 60000.00, '2021-01-15', 'HR'),
(2, 'Ivy Lee', 75000.50, '2020-05-22', 'Sales'),
(3, 'joe smith', 80000.75, '2019-08-10', 'Marketing'),
(4, 'John White', 90000.00, '2020-11-05', 'Finance'),
(5, 'Jane Hill', 55000.25, '2022-02-28', 'IT'),
(6, 'Dave West', 72000.00, '2020-03-12', 'Marketing'),
(7, 'Fanny Lee', 85000.50, '2018-06-25', 'Sales'),
(8, 'Amy Smith', 95000.25, '2019-11-30', 'Finance'),
(9, 'Ivy Hill', 62000.75, '2021-07-18', 'IT'),
(10, 'Joe White', 78000.00, '2022-04-05', 'Marketing'),
(11, 'John Lee', 68000.50, '2018-12-10', 'HR'),
(12, 'Jane West', 89000.25, '2017-09-15', 'Sales'),
(13, 'Dave Smith', 60000.75, '2022-01-08', NULL),
(14, 'Fanny White', 72000.00, '2019-04-22', 'IT'),
(15, 'Amy Hill', 84000.50, '2020-08-17', 'Marketing'),
(16, 'Ivy West', 92000.25, '2021-02-03', 'Finance'),
(17, 'Joe Lee', 58000.75, '2018-05-28', 'IT'),
(18, 'John Smith', 77000.00, '2019-10-10', 'HR'),
(19, 'Jane Hill', 81000.50, '2022-03-15', 'Sales'),
(20, 'Dave White', 70000.25, '2017-12-20', 'Marketing');

CREATE TABLE employees_clean AS
SELECT * FROM employees;
ALTER TABLE employees_clean ADD PRIMARY KEY (employee_id);

-- ---------------------------------------------------------------------
-- Step 1. Missing values
-- COUNT(column) ignores NULL, so the difference gives the missing values.
-- ---------------------------------------------------------------------
SELECT COUNT(*) - COUNT(employee_name) AS missing_name,
       COUNT(*) - COUNT(salary) AS missing_salary,
       COUNT(*) - COUNT(hire_date) AS missing_hire_date,
       COUNT(*) - COUNT(department) AS missing_department
FROM employees_clean;
-- Result:
--    missing_name | missing_salary | missing_hire_date | missing_department
--   --------------+----------------+-------------------+--------------------
--               0 |              0 |                 0 |                  1

-- The department of Dave Smith is unknown. Nothing in the data allows us to
-- guess it, so I use the label 'Unknown' instead of inventing a department.
UPDATE employees_clean
SET department = 'Unknown'
WHERE department IS NULL OR TRIM(department) = '';

SELECT employee_id, employee_name, department
FROM employees_clean
WHERE department = 'Unknown';
-- Result:
--    employee_id | employee_name | department
--   -------------+---------------+------------
--             13 | Dave Smith    | Unknown

-- ---------------------------------------------------------------------
-- Step 2. Structure: extra spaces and capital letters
-- ---------------------------------------------------------------------
SELECT employee_id, employee_name AS before, INITCAP(TRIM(employee_name)) AS after
FROM employees_clean
WHERE employee_name <> INITCAP(TRIM(employee_name));
-- Result:
--    employee_id |  before   |   after
--   -------------+-----------+-----------
--              3 | joe smith | Joe Smith

UPDATE employees_clean
SET employee_name = INITCAP(TRIM(employee_name)),
    department = TRIM(department);

-- ---------------------------------------------------------------------
-- Step 3. Duplicates (after step 2, so that 'joe smith' = 'Joe Smith')
-- ---------------------------------------------------------------------
-- Same name
SELECT employee_name, COUNT(*) AS number_of_rows
FROM employees_clean
GROUP BY employee_name
HAVING COUNT(*) > 1;
-- Result:
--    employee_name | number_of_rows
--   ---------------+----------------
--    Jane Hill     |              2

-- The two 'Jane Hill' have a different salary, hire date and department:
-- they are two different people, so both rows are kept.
SELECT * FROM employees_clean WHERE employee_name = 'Jane Hill';
-- Result:
--    employee_id | employee_name |  salary  | hire_date  | department
--   -------------+---------------+----------+------------+------------
--              5 | Jane Hill     | 55000.25 | 2022-02-28 | IT
--             19 | Jane Hill     | 81000.50 | 2022-03-15 | Sales

-- Only the rows with identical values in ALL the columns (except the id) would
-- be deleted. There are none here, but the query makes the script reusable.
WITH duplicates AS (
    SELECT employee_id,
           ROW_NUMBER() OVER (PARTITION BY employee_name, salary, hire_date, department
                              ORDER BY employee_id) AS row_number
    FROM employees_clean
)
DELETE FROM employees_clean
WHERE employee_id IN (SELECT employee_id FROM duplicates WHERE row_number > 1);

SELECT COUNT(*) AS rows_after_duplicates FROM employees_clean;
-- Result:
--    rows_after_duplicates
--   -----------------------
--                       20

-- ---------------------------------------------------------------------
-- Step 4. Data types: hire_date is text and becomes a real date
-- ---------------------------------------------------------------------
-- Check that every value has the format YYYY-MM-DD before the conversion
SELECT COUNT(*) AS invalid_dates
FROM employees_clean
WHERE hire_date !~ '^\d{4}-\d{2}-\d{2}$';
-- Result:
--    invalid_dates
--   ---------------
--                0

ALTER TABLE employees_clean
    ALTER COLUMN hire_date TYPE DATE USING hire_date::DATE,
    ALTER COLUMN employee_name SET NOT NULL,
    ALTER COLUMN department SET NOT NULL;

SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'employees_clean'
ORDER BY ordinal_position;
-- Result:
--     column_name  |     data_type
--   ---------------+-------------------
--    employee_id   | integer
--    employee_name | character varying
--    salary        | numeric
--    hire_date     | date
--    department    | character varying

-- ---------------------------------------------------------------------
-- Step 5. Outliers in the salaries, with the IQR rule
-- ---------------------------------------------------------------------
WITH quartiles AS (
    SELECT PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY salary) AS q1,
           PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY salary) AS q3
    FROM employees_clean
),
limits AS (
    SELECT q1 - 1.5 * (q3 - q1) AS lower_limit,
           q3 + 1.5 * (q3 - q1) AS upper_limit
    FROM quartiles
)
SELECT ROUND(lower_limit::NUMERIC, 2) AS lower_limit,
       ROUND(upper_limit::NUMERIC, 2) AS upper_limit,
       (SELECT MIN(salary) FROM employees_clean) AS lowest_salary,
       (SELECT MAX(salary) FROM employees_clean) AS highest_salary,
       (SELECT COUNT(*) FROM employees_clean e
        WHERE e.salary < l.lower_limit OR e.salary > l.upper_limit) AS outliers
FROM limits l;
-- Result:
--    lower_limit | upper_limit | lowest_salary | highest_salary | outliers
--   -------------+-------------+---------------+----------------+----------
--       39875.66 |   110875.41 |      55000.25 |       95000.25 |        0

-- All the salaries are inside the limits: there is no outlier to correct.

-- ---------------------------------------------------------------------
-- Step 6. Normalization: salary between 0 and 1 (min-max) and z-score
-- The real salary is kept, the new values are added in two columns.
-- ---------------------------------------------------------------------
ALTER TABLE employees_clean
    ADD COLUMN salary_min_max DECIMAL(5, 4),
    ADD COLUMN salary_z_score DECIMAL(6, 4);

UPDATE employees_clean
SET salary_min_max = (salary - stats.min_salary) / (stats.max_salary - stats.min_salary),
    salary_z_score = (salary - stats.mean_salary) / stats.std_salary
FROM (SELECT MIN(salary) AS min_salary, MAX(salary) AS max_salary,
             AVG(salary) AS mean_salary, STDDEV_POP(salary) AS std_salary
      FROM employees_clean) AS stats;

-- ---------------------------------------------------------------------
-- Final result
-- ---------------------------------------------------------------------
SELECT * FROM employees_clean ORDER BY employee_id;
-- Result:
--    employee_id | employee_name |  salary  | hire_date  | department | salary_min_max | salary_z_score
--   -------------+---------------+----------+------------+------------+----------------+----------------
--              1 | Amy West      | 60000.00 | 2021-01-15 | HR         |         0.1250 |        -1.2886
--              2 | Ivy Lee       | 75000.50 | 2020-05-22 | Sales      |         0.5000 |        -0.0127
--              3 | Joe Smith     | 80000.75 | 2019-08-10 | Marketing  |         0.6250 |         0.4126
--              4 | John White    | 90000.00 | 2020-11-05 | Finance    |         0.8750 |         1.2631
--              5 | Jane Hill     | 55000.25 | 2022-02-28 | IT         |         0.0000 |        -1.7139
--              6 | Dave West     | 72000.00 | 2020-03-12 | Marketing  |         0.4250 |        -0.2680
--              7 | Fanny Lee     | 85000.50 | 2018-06-25 | Sales      |         0.7500 |         0.8378
--              8 | Amy Smith     | 95000.25 | 2019-11-30 | Finance    |         1.0000 |         1.6884
--              9 | Ivy Hill      | 62000.75 | 2021-07-18 | IT         |         0.1750 |        -1.1185
--             10 | Joe White     | 78000.00 | 2022-04-05 | Marketing  |         0.5750 |         0.2424
--             11 | John Lee      | 68000.50 | 2018-12-10 | HR         |         0.3250 |        -0.6081
--             12 | Jane West     | 89000.25 | 2017-09-15 | Sales      |         0.8500 |         1.1780
--             13 | Dave Smith    | 60000.75 | 2022-01-08 | Unknown    |         0.1250 |        -1.2886
--             14 | Fanny White   | 72000.00 | 2019-04-22 | IT         |         0.4250 |        -0.2680
--             15 | Amy Hill      | 84000.50 | 2020-08-17 | Marketing  |         0.7250 |         0.7528
--             16 | Ivy West      | 92000.25 | 2021-02-03 | Finance    |         0.9250 |         1.4332
--             17 | Joe Lee       | 58000.75 | 2018-05-28 | IT         |         0.0750 |        -1.4587
--             18 | John Smith    | 77000.00 | 2019-10-10 | HR         |         0.5500 |         0.1573
--             19 | Jane Hill     | 81000.50 | 2022-03-15 | Sales      |         0.6500 |         0.4976
--             20 | Dave White    | 70000.25 | 2017-12-20 | Marketing  |         0.3750 |        -0.4380

-- Example of analysis with the clean table
SELECT department, COUNT(*) AS employees, ROUND(AVG(salary), 2) AS average_salary,
       MIN(hire_date) AS first_hire_date
FROM employees_clean
GROUP BY department
ORDER BY average_salary DESC;
-- Result:
--    department | employees | average_salary | first_hire_date
--   ------------+-----------+----------------+-----------------
--    Finance    |         3 |       92333.50 | 2019-11-30
--    Sales      |         4 |       82500.44 | 2017-09-15
--    Marketing  |         5 |       76800.30 | 2017-12-20
--    HR         |         3 |       68333.50 | 2018-12-10
--    IT         |         4 |       61750.44 | 2018-05-28
--    Unknown    |         1 |       60000.75 | 2022-01-08
