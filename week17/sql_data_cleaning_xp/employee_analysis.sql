-- Exercises XP: Transforming and Ensuring Data Cleaning With SQL (SQLite)
--
-- Before running: import the four CSV files (delimiter ";", column names in
-- the first line) as the tables salaries, employees, companies and functions.
--
-- Problems found in the files:
--   * dates are text in the format DD/MM/YYYY 00:00. DATE() cannot read this
--     format and would return NULL, so the date is rebuilt with SUBSTR()
--   * salaries use a decimal comma (6335,56)
--   * 186 rows of salaries are exact duplicates
--   * 70 salaries are empty
--   * spelling: 'Goianiaa', 'Commerciall', 'Construction Site s', ...
--   * 6 employees have a salary of 1,000,000 in January 2023

DROP TABLE IF EXISTS emp_dataset;
DROP TABLE IF EXISTS df_employee;

-- =====================================================================
-- EXERCISE 1: BUILDING A COMPREHENSIVE DATASET
-- =====================================================================

-- 1. Temporary table that joins the four tables. SELECT DISTINCT removes the
--    exact duplicates of the salaries.
CREATE TEMPORARY TABLE emp_dataset AS
SELECT DISTINCT
       s.employee_id, s.employee_name, s.date, s.salary, s.comp_name,
       e."GEN(M_F)", e.age,
       f.function_group,
       c.company_city, c.company_state, c.company_type, c.const_site_category
FROM salaries s
LEFT JOIN employees e ON e.employee_code_emp = s.employee_id
LEFT JOIN functions f ON f.function_code = s.func_code
LEFT JOIN companies c ON c.company_name = s.comp_name;

SELECT (SELECT COUNT(*) FROM salaries) AS rows_in_salaries,
       (SELECT COUNT(*) FROM emp_dataset) AS rows_without_duplicates;
-- Result:
--   rows_in_salaries | rows_without_duplicates
--   -----------------+------------------------
--   8049             | 7863

-- 2 to 4. Unique identifier (employee + month), real date, and final table
CREATE TABLE df_employee AS
SELECT employee_id || '_' || month_year AS id,
       month_year,
       employee_id,
       employee_name,
       gender,
       CAST(age AS INTEGER) AS age,
       salary,
       function_group,
       company_name,
       company_city,
       company_state,
       company_type,
       const_site_category
FROM (SELECT d.*,
             DATE(SUBSTR(date, 7, 4) || '-' || SUBSTR(date, 4, 2) || '-' || SUBSTR(date, 1, 2)) AS month_year,
             "GEN(M_F)" AS gender,
             comp_name AS company_name
      FROM emp_dataset d);

-- Check: the identifier is unique, and every date was converted
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT id) AS unique_ids,
       MIN(month_year) AS first_month, MAX(month_year) AS last_month,
       SUM(month_year IS NULL) AS missing_dates
FROM df_employee;
-- Result:
--   total_rows | unique_ids | first_month | last_month | missing_dates
--   -----------+------------+-------------+------------+--------------
--   7863       | 7863       | 2022-01-01  | 2023-01-01 | 0


-- =====================================================================
-- EXERCISE 2: CLEANING DATA
-- =====================================================================

-- 1. Observe the table
SELECT id, month_year, employee_name, gender, age, salary, function_group, company_city
FROM df_employee
LIMIT 5;
-- Result:
--   id               | month_year | employee_name     | gender | age | salary  | function_group | company_city
--   -----------------+------------+-------------------+--------+-----+---------+----------------+-------------
--   26193_2022-01-01 | 2022-01-01 | Jacob Smith       | M      | 38  | 6335,56 | Managers       | Goiania
--   25322_2022-01-01 | 2022-01-01 | Michael Johnson   | M      | 30  | 2619,35 | Administration | Goiania
--   27602_2022-01-01 | 2022-01-01 | Matthew Williams  | M      | 28  | 1221,67 | Administration | Goiania
--   27127_2022-01-01 | 2022-01-01 | Joshua Brown      | M      | 25  | 4000    | Engineering    | Goiania
--   23007_2022-01-01 | 2022-01-01 | Christopher Jones | M      | 25  | 3012,52 | Administration | Goiania

-- 2. Remove the unwanted spaces of all the text columns
UPDATE df_employee
SET id = TRIM(id),
    employee_id = TRIM(employee_id),
    employee_name = TRIM(employee_name),
    gender = TRIM(gender),
    salary = TRIM(salary),
    function_group = TRIM(function_group),
    company_name = TRIM(company_name),
    company_city = TRIM(company_city),
    company_state = TRIM(company_state),
    company_type = TRIM(company_type),
    const_site_category = TRIM(const_site_category);

-- 3. Missing or empty values, by column
SELECT SUM(id IS NULL OR id = '') AS id,
       SUM(month_year IS NULL) AS month_year,
       SUM(employee_name IS NULL OR employee_name = '') AS employee_name,
       SUM(gender IS NULL OR gender = '') AS gender,
       SUM(age IS NULL) AS age,
       SUM(salary IS NULL OR salary = '') AS salary,
       SUM(function_group IS NULL OR function_group = '') AS function_group,
       SUM(company_name IS NULL OR company_name = '') AS company_name,
       SUM(company_city IS NULL OR company_city = '') AS company_city,
       SUM(company_type IS NULL OR company_type = '') AS company_type,
       SUM(const_site_category IS NULL OR const_site_category = '') AS const_site_category
FROM df_employee;
-- Result:
--   id | month_year | employee_name | gender | age | salary | function_group | company_name | company_city | company_type | const_site_category
--   ---+------------+---------------+--------+-----+--------+----------------+--------------+--------------+--------------+--------------------
--   0  | 0          | 0             | 0      | 0   | 70     | 0              | 0            | 0            | 0            | 1008

-- The empty const_site_category are normal: offices are not construction
-- sites. These rows must NOT be deleted, they only receive a clear label.
UPDATE df_employee
SET const_site_category = 'Not a construction site'
WHERE const_site_category IS NULL OR const_site_category = '';

-- 4. Delete the rows without a salary
DELETE FROM df_employee
WHERE salary IS NULL OR salary = '';

-- 5. Correct the spelling
UPDATE df_employee SET company_city = 'Goiania' WHERE company_city = 'Goianiaa';
UPDATE df_employee SET const_site_category = 'Commercial' WHERE const_site_category = 'Commerciall';
UPDATE df_employee SET company_type = 'Construction Site' WHERE company_type IN ('Construction Site s', 'Construction Sites');
UPDATE df_employee SET company_state = 'Goias' WHERE company_state = 'GOIAS';

-- 6. Salary: decimal comma -> decimal point, so that AVG() reads the numbers
UPDATE df_employee SET salary = CAST(REPLACE(salary, ',', '.') AS REAL);

SELECT COUNT(*) AS rows_after_cleaning,
       (SELECT GROUP_CONCAT(company_city, ', ') FROM (SELECT DISTINCT company_city FROM df_employee ORDER BY 1)) AS cities
FROM df_employee;
-- Result:
--   rows_after_cleaning | cities
--   --------------------+--------------------------
--   7793                | Brasilia, Goiania, Palmas

-- 7. Impossible salaries
SELECT employee_name, month_year, function_group, salary
FROM df_employee
WHERE CAST(salary AS REAL) > 100000;
-- Result:
--   employee_name    | month_year | function_group | salary
--   -----------------+------------+----------------+----------
--   Mitchell Griffin | 2023-01-01 | Professionals  | 1000000.0
--   Bradley Wallace  | 2023-01-01 | Professionals  | 1000000.0
--   Alyssa Jarvis    | 2023-01-01 | Professionals  | 1000000.0
--   Jimmie Stuart    | 2023-01-01 | Assistants     | 1000000.0
--   Autumn Key       | 2023-01-01 | Assistants     | 1000000.0
--   Andreas Oconnell | 2023-01-01 | Assistants     | 1000000.0

-- These six salaries (the next highest is 6,335.56) are input errors.
-- The employees are real, so the rows are kept for the counts, but the salary
-- becomes NULL: AVG() ignores it.
UPDATE df_employee SET salary = NULL WHERE CAST(salary AS REAL) > 100000;

-- =====================================================================
-- EXERCISE 3: CURRENT EMPLOYEES BY COMPANY
-- =====================================================================
-- "Today" = the most recent month of the dataset (January 2023). The rows
-- without a salary were deleted in exercise 2, as requested, so the employees
-- without a salary in this month (28) are not counted.
SELECT company_name, COUNT(DISTINCT employee_id) AS employees
FROM df_employee
WHERE month_year = (SELECT MAX(month_year) FROM df_employee)
GROUP BY company_name
ORDER BY employees DESC, company_name;
-- Result:
--   company_name                    | employees
--   --------------------------------+----------
--   The Crossings at Falcon Point   | 107
--   Regional Hospital               | 82
--   The Terraces at Diamond Heights | 75
--   The Glades at Maplewood         | 60
--   The Greens at Fairway Hills     | 57
--   The Pines at Windward           | 57
--   The Sanctuary at Briarcliff     | 43
--   The Meadows at Sunset Ridge     | 39
--   The Oasis at Desert Springs     | 39
--   DM Company Head Quarters        | 35
--   DM Company Development Center   | 24
--   DM Company RH Center            | 12
--   The Landings at Ocean Breeze    | 4
--   The Grove at Parkside           | 3
--   The Villas at Hunter's Glen     | 3
--   The Arbors at Willow Creek      | 2
--   The Residences at Westlake      | 2
--   The Waters at Lake Austin       | 2
--   The Retreat at Oak Forest       | 1
--   The Summit at Laurel Canyon     | 1


-- =====================================================================
-- EXERCISE 4: EMPLOYEES BY CITY AND OVER TIME
-- =====================================================================

-- 1. Employees by city in the most recent month, with the percentage
SELECT company_city,
       COUNT(DISTINCT employee_id) AS employees,
       ROUND(100.0 * COUNT(DISTINCT employee_id) / SUM(COUNT(DISTINCT employee_id)) OVER (), 1) AS percentage
FROM df_employee
WHERE month_year = (SELECT MAX(month_year) FROM df_employee)
GROUP BY company_city
ORDER BY employees DESC;
-- Result:
--   company_city | employees | percentage
--   -------------+-----------+-----------
--   Goiania      | 410       | 63.3
--   Brasilia     | 192       | 29.6
--   Palmas       | 46        | 7.1

-- 2. Total number of employees each month
SELECT month_year, COUNT(DISTINCT employee_id) AS employees
FROM df_employee
GROUP BY month_year
ORDER BY month_year;
-- Result:
--   month_year | employees
--   -----------+----------
--   2022-01-01 | 518
--   2022-02-01 | 520
--   2022-03-01 | 519
--   2022-04-01 | 602
--   2022-05-01 | 611
--   2022-06-01 | 627
--   2022-07-01 | 600
--   2022-08-01 | 620
--   2022-09-01 | 633
--   2022-10-01 | 592
--   2022-11-01 | 660
--   2022-12-01 | 643
--   2023-01-01 | 648

-- 3. Average number of employees per month
SELECT ROUND(AVG(employees), 1) AS average_employees_per_month
FROM (SELECT COUNT(DISTINCT employee_id) AS employees
      FROM df_employee
      GROUP BY month_year);
-- Result:
--   average_employees_per_month
--   ---------------------------
--   599.5


-- =====================================================================
-- EXERCISE 5: EMPLOYMENT TRENDS AND SALARY
-- =====================================================================

-- 1. Months with the minimum and the maximum number of employees
WITH monthly AS (
    SELECT month_year, COUNT(DISTINCT employee_id) AS employees
    FROM df_employee
    GROUP BY month_year
)
SELECT CASE WHEN employees = (SELECT MIN(employees) FROM monthly) THEN 'minimum' ELSE 'maximum' END AS level,
       month_year, employees
FROM monthly
WHERE employees IN ((SELECT MIN(employees) FROM monthly), (SELECT MAX(employees) FROM monthly))
ORDER BY employees;
-- Result:
--   level   | month_year | employees
--   --------+------------+----------
--   minimum | 2022-01-01 | 518
--   maximum | 2022-11-01 | 660

-- 2. Monthly average number of employees by function group.
-- The sum is divided by the 13 months of the dataset, so a group that is
-- absent in one month counts as 0 for this month.
SELECT function_group,
       ROUND(1.0 * COUNT(*) / (SELECT COUNT(DISTINCT month_year) FROM df_employee), 1) AS average_employees_per_month
FROM df_employee
GROUP BY function_group
ORDER BY average_employees_per_month DESC;
-- Result:
--   function_group         | average_employees_per_month
--   -----------------------+----------------------------
--   Professionals          | 253.3
--   Assistants             | 214.3
--   Administration         | 50.3
--   Production Supervisors | 28.7
--   Machine Operators      | 19.7
--   Engineering            | 14.8
--   Trainees               | 12.2
--   Managers               | 6.2

-- 3. Annual average salary. "Average monthly salary" is the average of all the
-- monthly salaries of the year; the annual salary is 12 times this value.
SELECT STRFTIME('%Y', month_year) AS year,
       COUNT(DISTINCT month_year) AS months,
       ROUND(AVG(salary), 2) AS average_monthly_salary,
       ROUND(12 * AVG(salary), 2) AS average_annual_salary
FROM df_employee
GROUP BY year;
-- Result:
--   year | months | average_monthly_salary | average_annual_salary
--   -----+--------+------------------------+----------------------
--   2022 | 12     | 1664.33                | 19971.93
--   2023 | 1      | 1643.09                | 19717.13

-- Note: 2023 contains only January, so 2022 is the only complete year.
-- With the six salaries of 1,000,000, the average of January 2023 would be more
-- than six times too high.
