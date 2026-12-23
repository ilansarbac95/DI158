-- Daily challenge: Advanced Movie Data Analysis (PostgreSQL, schema movies)
-- First run:  SET search_path TO movies, public;
--
-- In this database, a budget or a revenue equal to 0 means "unknown",
-- so these values are excluded from the calculations.

-- ---------------------------------------------------------------------
-- Task 1. Average budget growth rate of each production company
-- LAG() gives the budget of the previous movie of the same company.
-- Choices: budgets below 100,000 are excluded (many are errors, such as a
-- budget of 1 dollar, and give growth rates of millions of %), and a company
-- needs at least 10 movies, because an average of one or two rates means
-- little.
-- ---------------------------------------------------------------------
WITH company_budgets AS (
    SELECT pc.company_id, pc.company_name, m.budget,
           LAG(m.budget) OVER (PARTITION BY pc.company_id
                               ORDER BY m.release_date, m.movie_id) AS previous_budget
    FROM movie m
    JOIN movie_company mc ON mc.movie_id = m.movie_id
    JOIN production_company pc ON pc.company_id = mc.company_id
    WHERE m.budget >= 100000
),
growth AS (
    SELECT company_id, company_name,
           100.0 * (budget - previous_budget) / previous_budget AS growth_rate
    FROM company_budgets
    WHERE previous_budget IS NOT NULL
)
SELECT company_name,
       COUNT(*) + 1 AS movies,
       ROUND(AVG(growth_rate), 1) AS average_growth_pct,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY growth_rate)::NUMERIC, 1) AS median_growth_pct
FROM growth
GROUP BY company_id, company_name
HAVING COUNT(*) + 1 >= 10
ORDER BY average_growth_pct DESC, company_name
LIMIT 10;
-- Result:
--          company_name        | movies | average_growth_pct | median_growth_pct
--   ---------------------------+--------+--------------------+-------------------
--    DC Comics                 |     15 |              979.3 |              20.1
--    Platinum Dunes            |     13 |              878.5 |              62.1
--    DC Entertainment          |     12 |              682.8 |              25.0
--    Paramount Vantage         |     11 |              473.6 |              -3.1
--    MTV Films                 |     18 |              469.7 |             -20.0
--    Millennium Films          |     27 |              453.4 |               9.2
--    Miramax Films             |     79 |              453.0 |              -2.4
--    Cruise/Wagner Productions |     13 |              350.9 |             -14.1
--    Summit Entertainment      |     52 |              348.7 |               0.0
--    Vertigo Entertainment     |     15 |              347.5 |              52.4

-- Reading: the average is much higher than the median, because one very small
-- budget followed by a big one creates a huge growth rate. The median describes
-- the usual change better.

-- ---------------------------------------------------------------------
-- Task 2. Actor with the most movies rated above the average
-- Movies without votes (vote_count = 0) have a rating of 0: excluded.
-- ---------------------------------------------------------------------
WITH rated_movies AS (
    SELECT movie_id, vote_average,
           AVG(vote_average) OVER () AS overall_average
    FROM movie
    WHERE vote_count > 0
),
actor_movies AS (
    SELECT DISTINCT mc.person_id, rm.movie_id, rm.vote_average, rm.overall_average
    FROM movie_cast mc
    JOIN rated_movies rm ON rm.movie_id = mc.movie_id
),
actor_counts AS (
    SELECT person_id,
           COUNT(*) FILTER (WHERE vote_average > overall_average) AS high_rated_movies,
           COUNT(*) AS all_movies
    FROM actor_movies
    GROUP BY person_id
),
ranked AS (
    SELECT *, RANK() OVER (ORDER BY high_rated_movies DESC) AS actor_rank
    FROM actor_counts
)
SELECT r.actor_rank, p.person_name, r.high_rated_movies, r.all_movies,
       ROUND(100.0 * r.high_rated_movies / r.all_movies, 1) AS high_rated_pct
FROM ranked r
JOIN person p ON p.person_id = r.person_id
WHERE r.actor_rank <= 5
ORDER BY r.actor_rank, p.person_name;
-- Result:
--    actor_rank |    person_name    | high_rated_movies | all_movies | high_rated_pct
--   ------------+-------------------+-------------------+------------+----------------
--             1 | Samuel L. Jackson |                41 |         67 |           61.2
--             2 | Matt Damon        |                36 |         48 |           75.0
--             3 | Morgan Freeman    |                33 |         46 |           71.7
--             4 | Robert De Niro    |                31 |         57 |           54.4
--             5 | Brad Pitt         |                30 |         38 |           78.9

-- ---------------------------------------------------------------------
-- Task 3. Rolling average revenue of the last three movies of each genre
-- ROWS BETWEEN 2 PRECEDING AND CURRENT ROW = the current movie and the two
-- movies before it. The result displays the most recent movie of each genre.
-- ---------------------------------------------------------------------
WITH genre_revenue AS (
    SELECT g.genre_name, m.title, m.release_date, m.revenue,
           AVG(m.revenue) OVER (PARTITION BY g.genre_id
                                ORDER BY m.release_date, m.movie_id
                                ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS rolling_average,
           ROW_NUMBER() OVER (PARTITION BY g.genre_id
                              ORDER BY m.release_date DESC, m.movie_id DESC) AS recency
    FROM movie m
    JOIN movie_genres mg ON mg.movie_id = m.movie_id
    JOIN genre g ON g.genre_id = mg.genre_id
    WHERE m.revenue > 0
)
SELECT genre_name, title AS latest_movie, release_date, revenue,
       ROUND(rolling_average) AS rolling_average_3_movies
FROM genre_revenue
WHERE recency = 1
ORDER BY rolling_average_3_movies DESC;
-- Result:
--      genre_name    |        latest_movie        | release_date |  revenue  | rolling_average_3_movies
--   -----------------+----------------------------+--------------+-----------+--------------------------
--    Animation       | Sausage Party              | 2016-07-11   | 140752617 |                455496823
--    Action          | Suicide Squad              | 2016-08-02   | 745000000 |                412494971
--    Family          | Pete's Dragon              | 2016-08-10   | 143695338 |                400999745
--    Science Fiction | Suicide Squad              | 2016-08-02   | 745000000 |                388490605
--    Fantasy         | Pete's Dragon              | 2016-08-10   | 143695338 |                372614282
--    Adventure       | Pete's Dragon              | 2016-08-10   | 143695338 |                321898446
--    Crime           | Suicide Squad              | 2016-08-02   | 745000000 |                281381373
--    Western         | Jane Got a Gun             | 2016-01-01   |   1397284 |                230035968
--    Comedy          | Bad Moms                   | 2016-07-28   | 183936074 |                184612067
--    Thriller        | Jason Bourne               | 2016-07-27   | 415484914 |                158342918
--    Mystery         | Nerve                      | 2016-07-27   |  83707310 |                153010864
--    Music           | We Are Your Friends        | 2015-08-26   |  11122090 |                111756713
--    Romance         | Me Before You              | 2016-06-02   | 207945075 |                104414218
--    Horror          | シン・ゴジラ               | 2016-07-29   |  77000000 |                 79898304
--    War             | Free State of Jones        | 2016-06-24   |  25035950 |                 64815773
--    Drama           | The Birth of a Nation      | 2016-09-09   |  15861566 |                 62307626
--    History         | Free State of Jones        | 2016-06-24   |  25035950 |                 41095947
--    Documentary     | Kevin Hart: Let Me Explain | 2013-07-03   |  32230907 |                 10928927
--    Foreign         | Burn                       | 2012-11-01   |    111300 |                   403769

-- ---------------------------------------------------------------------
-- Task 4. Highest-grossing movie series, based on shared keywords
-- The instructions define a series by a shared keyword. The first query
-- applies this definition to all the keywords.
-- ---------------------------------------------------------------------
WITH keyword_movies AS (
    SELECT k.keyword_name, m.movie_id, m.revenue,
           SUM(m.revenue) OVER (PARTITION BY k.keyword_id) AS total_revenue,
           COUNT(*) OVER (PARTITION BY k.keyword_id) AS movies
    FROM movie m
    JOIN movie_keywords mk ON mk.movie_id = m.movie_id
    JOIN keyword k ON k.keyword_id = mk.keyword_id
    WHERE m.revenue > 0
)
SELECT DISTINCT keyword_name, movies, total_revenue
FROM keyword_movies
WHERE movies > 1
ORDER BY total_revenue DESC
LIMIT 5;
-- Result:
--        keyword_name     | movies | total_revenue
--   ----------------------+--------+---------------
--    duringcreditsstinger |    278 |   57827617707
--    3d                   |     91 |   38821575006
--    aftercreditsstinger  |    152 |   37735182966
--    based on novel       |    179 |   28330574606
--    sequel               |     89 |   26416350086

-- These keywords are themes or production notes, not real series. The second
-- query keeps only the keywords that name a universe or a saga.
WITH series_movies AS (
    SELECT k.keyword_name, m.revenue
    FROM movie m
    JOIN movie_keywords mk ON mk.movie_id = m.movie_id
    JOIN keyword k ON k.keyword_id = mk.keyword_id
    WHERE m.revenue > 0
      AND (k.keyword_name LIKE '%cinematic universe%'
           OR k.keyword_name LIKE '%extended universe%'
           OR k.keyword_name = 'middle-earth (tolkien)')
),
totals AS (
    SELECT keyword_name, COUNT(*) AS movies, SUM(revenue) AS total_revenue
    FROM series_movies
    GROUP BY keyword_name
)
SELECT RANK() OVER (ORDER BY total_revenue DESC) AS series_rank,
       keyword_name, movies, total_revenue
FROM totals
WHERE movies > 1
ORDER BY series_rank
LIMIT 5;
-- Result:
--    series_rank |       keyword_name        | movies | total_revenue
--   -------------+---------------------------+--------+---------------
--              1 | marvel cinematic universe |     13 |   10138400680
--              2 | middle-earth (tolkien)    |      5 |    4893668099
--              3 | dc extended universe      |      3 |    2281105712

-- Answer: the Marvel Cinematic Universe is the highest-grossing series that
-- can be identified with keywords. Limit: sagas such as Harry Potter or Star
-- Wars have no keyword of their own in this database, so they cannot be
-- compared with this method.
