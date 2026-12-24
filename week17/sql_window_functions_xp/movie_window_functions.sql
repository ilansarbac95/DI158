-- Exercises XP: Introduction to SQL Window Functions (PostgreSQL, schema movies)
-- First run:  SET search_path TO movies, public;
--
-- A budget or a revenue of 0 means "unknown" in this database: these movies
-- are excluded from the calculations on money. LIMIT and the filters on the
-- final result only shorten the display.

-- =====================================================================
-- EXERCISE 1: MOVIE RANKINGS AND ANALYSIS
-- =====================================================================

-- ---------------------------------------------------------------------
-- Task 1. Rank of the movies by popularity within each genre (top 2 shown)
-- ---------------------------------------------------------------------
SELECT genre_name, title, popularity, popularity_rank
FROM (SELECT g.genre_name, m.title, ROUND(m.popularity, 1) AS popularity,
             RANK() OVER (PARTITION BY g.genre_id ORDER BY m.popularity DESC) AS popularity_rank
      FROM movie m
      JOIN movie_genres mg ON mg.movie_id = m.movie_id
      JOIN genre g ON g.genre_id = mg.genre_id) AS ranked
WHERE popularity_rank <= 2
ORDER BY genre_name, popularity_rank;
-- Result:
--      genre_name    |                         title                          | popularity | popularity_rank
--   -----------------+--------------------------------------------------------+------------+-----------------
--    Action          | Deadpool                                               |      514.6 |               1
--    Action          | Guardians of the Galaxy                                |      481.1 |               2
--    Adventure       | Minions                                                |      875.6 |               1
--    Adventure       | Interstellar                                           |      724.2 |               2
--    Animation       | Minions                                                |      875.6 |               1
--    Animation       | Big Hero 6                                             |      203.7 |               2
--    Comedy          | Minions                                                |      875.6 |               1
--    Comedy          | Deadpool                                               |      514.6 |               2
--    Crime           | The Dark Knight                                        |      187.3 |               1
--    Crime           | The Godfather                                          |      143.7 |               2
--    Documentary     | Jackass 3D                                             |       21.0 |               1
--    Documentary     | La Marche de l'empereur                                |       17.5 |               2
--    Drama           | Interstellar                                           |      724.2 |               1
--    Drama           | Dawn of the Planet of the Apes                         |      243.8 |               2
--    Family          | Minions                                                |      875.6 |               1
--    Family          | Big Hero 6                                             |      203.7 |               2
--    Fantasy         | Pirates of the Caribbean: The Curse of the Black Pearl |      272.0 |               1
--    Fantasy         | Batman v Superman: Dawn of Justice                     |      155.8 |               2
--    Foreign         | Water                                                  |        2.8 |               1
--    Foreign         | Partition                                              |        2.1 |               2
--    History         | The Imitation Game                                     |      145.4 |               1
--    History         | Schindler's List                                       |      104.5 |               2
--    Horror          | It Follows                                             |      100.9 |               1
--    Horror          | Alien                                                  |       94.2 |               2
--    Music           | Pitch Perfect 2                                        |       71.5 |               1
--    Music           | Into the Woods                                         |       65.9 |               2
--    Mystery         | Inception                                              |      167.6 |               1
--    Mystery         | Gone Girl                                              |      143.0 |               2
--    Romance         | Forrest Gump                                           |      138.1 |               1
--    Romance         | Twilight                                               |      127.1 |               2
--    Science Fiction | Interstellar                                           |      724.2 |               1
--    Science Fiction | Guardians of the Galaxy                                |      481.1 |               2
--    TV Movie        | Sharknado                                              |       20.5 |               1
--    TV Movie        | High School Musical                                    |       16.5 |               2
--    Thriller        | Mad Max: Fury Road                                     |      434.3 |               1
--    Thriller        | Jurassic World                                         |      418.7 |               2
--    War             | The Imitation Game                                     |      145.4 |               1
--    War             | Fury                                                   |      139.6 |               2
--    Western         | The Revenant                                           |      100.6 |               1
--    Western         | Il buono, il brutto, il cattivo                        |       88.4 |               2

-- ---------------------------------------------------------------------
-- Task 2. Quartiles of revenue within each production company (NTILE),
-- and top 3 movies of each company (ROW_NUMBER).
-- NTILE(4) gives the quartile but does not isolate 3 movies, so both
-- functions are used. Quartile 1 = highest revenues.
-- Display: the three companies with the highest total revenue.
-- ---------------------------------------------------------------------
WITH company_movies AS (
    SELECT pc.company_id, pc.company_name, m.title, m.revenue,
           NTILE(4) OVER (PARTITION BY pc.company_id ORDER BY m.revenue DESC, m.movie_id) AS quartile,
           ROW_NUMBER() OVER (PARTITION BY pc.company_id ORDER BY m.revenue DESC, m.movie_id) AS position,
           SUM(m.revenue) OVER (PARTITION BY pc.company_id) AS company_revenue
    FROM movie m
    JOIN movie_company mc ON mc.movie_id = m.movie_id
    JOIN production_company pc ON pc.company_id = mc.company_id
    WHERE m.revenue > 0
),
ranked_companies AS (
    SELECT *, DENSE_RANK() OVER (ORDER BY company_revenue DESC, company_id) AS company_rank
    FROM company_movies
)
SELECT company_name, title, revenue, quartile, position
FROM ranked_companies
WHERE position <= 3 AND company_rank <= 3
ORDER BY company_rank, position;
-- Result:
--       company_name    |                  title                   |  revenue   | quartile | position
--   --------------------+------------------------------------------+------------+----------+----------
--    Warner Bros.       | The Dark Knight Rises                    | 1084939099 |        1 |        1
--    Warner Bros.       | The Dark Knight                          | 1004558444 |        1 |        2
--    Warner Bros.       | Harry Potter and the Philosopher's Stone |  976475550 |        1 |        3
--    Universal Pictures | Furious 7                                | 1506249360 |        1 |        1
--    Universal Pictures | Minions                                  | 1156730962 |        1 |        2
--    Universal Pictures | Despicable Me 2                          |  970761885 |        1 |        3
--    Paramount Pictures | Titanic                                  | 1845034188 |        1 |        1
--    Paramount Pictures | The Avengers                             | 1519557910 |        1 |        2
--    Paramount Pictures | Transformers: Dark of the Moon           | 1123746996 |        1 |        3

-- ---------------------------------------------------------------------
-- Task 3. Running total of the budgets within each genre, by release date
-- Display: first 5 movies of the genre Western.
-- ---------------------------------------------------------------------
SELECT genre_name, title, release_date, budget, running_total_budget
FROM (SELECT g.genre_name, m.title, m.release_date, m.budget, m.movie_id,
             SUM(m.budget) OVER (PARTITION BY g.genre_id
                                 ORDER BY m.release_date, m.movie_id
                                 ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total_budget
      FROM movie m
      JOIN movie_genres mg ON mg.movie_id = m.movie_id
      JOIN genre g ON g.genre_id = mg.genre_id
      WHERE m.budget > 0) AS totals
WHERE genre_name = 'Western'
ORDER BY release_date, movie_id
LIMIT 5;
-- Result:
--    genre_name |          title           | release_date | budget  | running_total_budget
--   ------------+--------------------------+--------------+---------+----------------------
--    Western    | Duel in the Sun          | 1946-12-31   | 6000000 |              6000000
--    Western    | Red River                | 1948-08-26   | 3000000 |              9000000
--    Western    | She Wore a Yellow Ribbon | 1949-10-22   | 1600000 |             10600000
--    Western    | Annie Get Your Gun       | 1950-05-17   | 3768785 |             14368785
--    Western    | High Noon                | 1952-03-27   |  730000 |             15098785

-- ---------------------------------------------------------------------
-- Task 4. Most recent movie of each genre
-- ---------------------------------------------------------------------
SELECT DISTINCT g.genre_name,
       FIRST_VALUE(m.title) OVER latest AS most_recent_movie,
       FIRST_VALUE(m.release_date) OVER latest AS release_date
FROM movie m
JOIN movie_genres mg ON mg.movie_id = m.movie_id
JOIN genre g ON g.genre_id = mg.genre_id
WHERE m.release_date IS NOT NULL
WINDOW latest AS (PARTITION BY g.genre_id ORDER BY m.release_date DESC, m.movie_id)
ORDER BY release_date DESC, g.genre_name;
-- Result:
--      genre_name    |       most_recent_movie        | release_date
--   -----------------+--------------------------------+--------------
--    Comedy          | Growing Up Smith               | 2017-02-03
--    Drama           | Growing Up Smith               | 2017-02-03
--    Family          | Growing Up Smith               | 2017-02-03
--    Romance         | Two Lovers and a Bear          | 2016-10-02
--    Adventure       | Kicks                          | 2016-09-09
--    Horror          | Antibirth                      | 2016-09-02
--    Fantasy         | Pete's Dragon                  | 2016-08-10
--    Action          | Suicide Squad                  | 2016-08-02
--    Crime           | Suicide Squad                  | 2016-08-02
--    Science Fiction | Suicide Squad                  | 2016-08-02
--    History         | 인천상륙작전                   | 2016-07-27
--    Mystery         | Nerve                          | 2016-07-27
--    Thriller        | Jason Bourne                   | 2016-07-27
--    War             | 인천상륙작전                   | 2016-07-27
--    Animation       | Sausage Party                  | 2016-07-11
--    Music           | Alleluia! The Devil's Carnival | 2016-03-29
--    Western         | Jane Got a Gun                 | 2016-01-01
--    Documentary     | To Be Frank, Sinatra at 100    | 2015-12-12
--    TV Movie        | Signed, Sealed, Delivered      | 2013-10-13
--    Foreign         | Burn                           | 2012-11-01


-- =====================================================================
-- EXERCISE 2: CAST AND CREW PERFORMANCE
-- =====================================================================

-- ---------------------------------------------------------------------
-- Task 1. Rank of the actors by number of movies
-- COUNT(DISTINCT) because an actor can play several characters in a movie.
-- ---------------------------------------------------------------------
SELECT p.person_name,
       COUNT(DISTINCT mc.movie_id) AS movies,
       DENSE_RANK() OVER (ORDER BY COUNT(DISTINCT mc.movie_id) DESC) AS actor_rank
FROM movie_cast mc
JOIN person p ON p.person_id = mc.person_id
GROUP BY p.person_id, p.person_name
ORDER BY actor_rank, p.person_name
LIMIT 10;
-- Result:
--       person_name    | movies | actor_rank
--   -------------------+--------+------------
--    Samuel L. Jackson |     67 |          1
--    Robert De Niro    |     57 |          2
--    Bruce Willis      |     51 |          3
--    Matt Damon        |     48 |          4
--    Morgan Freeman    |     46 |          5
--    Steve Buscemi     |     43 |          6
--    Liam Neeson       |     41 |          7
--    Johnny Depp       |     40 |          8
--    Owen Wilson       |     40 |          8
--    Alec Baldwin      |     39 |          9

-- ---------------------------------------------------------------------
-- Task 2. Director with the highest average rating
-- ---------------------------------------------------------------------
-- Without any condition, the winners are directors with a single movie rated
-- by very few people:
WITH director_ratings AS (
    SELECT p.person_id, p.person_name, AVG(m.vote_average) AS average_rating,
           COUNT(*) AS movies, SUM(m.vote_count) AS votes
    FROM (SELECT DISTINCT movie_id, person_id FROM movie_crew WHERE job = 'Director') AS d
    JOIN person p ON p.person_id = d.person_id
    JOIN movie m ON m.movie_id = d.movie_id
    WHERE m.vote_count > 0
    GROUP BY p.person_id, p.person_name
),
ranked AS (
    SELECT *, RANK() OVER (ORDER BY average_rating DESC) AS director_rank
    FROM director_ratings
)
SELECT person_name, ROUND(average_rating, 2) AS average_rating, movies, votes
FROM ranked
WHERE director_rank = 1
ORDER BY person_name;
-- Result:
--    person_name | average_rating | movies | votes
--   -------------+----------------+--------+-------
--    Gary Sinyor |          10.00 |      1 |     1

-- A more reliable answer: at least 5 movies with 100 votes or more
WITH director_ratings AS (
    SELECT p.person_id, p.person_name, AVG(m.vote_average) AS average_rating, COUNT(*) AS movies
    FROM (SELECT DISTINCT movie_id, person_id FROM movie_crew WHERE job = 'Director') AS d
    JOIN person p ON p.person_id = d.person_id
    JOIN movie m ON m.movie_id = d.movie_id
    WHERE m.vote_count >= 100
    GROUP BY p.person_id, p.person_name
    HAVING COUNT(*) >= 5
),
ranked AS (
    SELECT *, RANK() OVER (ORDER BY average_rating DESC) AS director_rank
    FROM director_ratings
)
SELECT director_rank, person_name, ROUND(average_rating, 2) AS average_rating, movies
FROM ranked
WHERE director_rank <= 5
ORDER BY director_rank, person_name;
-- Result:
--    director_rank |    person_name    | average_rating | movies
--   ---------------+-------------------+----------------+--------
--                1 | Christopher Nolan |           7.80 |      8
--                2 | Stanley Kubrick   |           7.68 |      6
--                3 | Quentin Tarantino |           7.55 |     10
--                4 | David Lynch       |           7.44 |      5
--                5 | Wes Anderson      |           7.41 |      7

-- ---------------------------------------------------------------------
-- Task 3. Cumulative revenue of the movies of each actor
-- The total grows with each movie. Display: the actor with the highest total,
-- first and last movies are visible in the order of release.
-- ---------------------------------------------------------------------
WITH actor_movies AS (
    SELECT DISTINCT mc.person_id, m.movie_id, m.title, m.release_date, m.revenue
    FROM movie_cast mc
    JOIN movie m ON m.movie_id = mc.movie_id
    WHERE m.revenue > 0
),
cumulative AS (
    SELECT person_id, title, release_date, revenue,
           SUM(revenue) OVER (PARTITION BY person_id ORDER BY release_date, movie_id
                              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue,
           ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY release_date DESC, movie_id DESC) AS last_first
    FROM actor_movies
)
SELECT p.person_name, c.cumulative_revenue AS total_cumulative_revenue, c.title AS last_movie
FROM cumulative c
JOIN person p ON p.person_id = c.person_id
WHERE c.last_first = 1
ORDER BY c.cumulative_revenue DESC
LIMIT 5;
-- Result:
--       person_name    | total_cumulative_revenue |      last_movie
--   -------------------+--------------------------+----------------------
--    Stan Lee          |              17364063582 | X-Men: Apocalypse
--    Samuel L. Jackson |              14806065788 | The Legend of Tarzan
--    John Ratzenberger |              11038044745 | The Good Dinosaur
--    Hugo Weaving      |              10822190781 | Strangerland
--    Frank Welker      |              10491090164 | Big Hero 6

-- Detail of the running total for one actor (last 5 movies of Tom Hanks)
WITH actor_movies AS (
    SELECT DISTINCT p.person_name, m.movie_id, m.title, m.release_date, m.revenue
    FROM movie_cast mc
    JOIN movie m ON m.movie_id = mc.movie_id
    JOIN person p ON p.person_id = mc.person_id
    WHERE m.revenue > 0 AND p.person_name = 'Tom Hanks'
)
SELECT person_name, title, release_date, revenue,
       SUM(revenue) OVER (ORDER BY release_date, movie_id) AS cumulative_revenue
FROM actor_movies
ORDER BY release_date DESC
LIMIT 5;
-- Result:
--    person_name |               title               | release_date |  revenue  | cumulative_revenue
--   -------------+-----------------------------------+--------------+-----------+--------------------
--    Tom Hanks   | Bridge of Spies                   | 2015-10-15   | 165478348 |         8880321218
--    Tom Hanks   | Saving Mr. Banks                  | 2013-11-16   | 112544580 |         8714842870
--    Tom Hanks   | Captain Phillips                  | 2013-10-10   |  95000000 |         8602298290
--    Tom Hanks   | Cloud Atlas                       | 2012-10-26   | 130482868 |         8507298290
--    Tom Hanks   | Extremely Loud & Incredibly Close | 2011-12-24   |  55247881 |         8376815422

-- ---------------------------------------------------------------------
-- Task 4. Director whose movies have the highest total budget
-- ---------------------------------------------------------------------
WITH director_budgets AS (
    SELECT DISTINCT d.person_id,
           SUM(m.budget) OVER (PARTITION BY d.person_id) AS total_budget,
           COUNT(*) OVER (PARTITION BY d.person_id) AS movies
    FROM (SELECT DISTINCT movie_id, person_id FROM movie_crew WHERE job = 'Director') AS d
    JOIN movie m ON m.movie_id = d.movie_id
    WHERE m.budget > 0
),
ranked AS (
    SELECT *, RANK() OVER (ORDER BY total_budget DESC) AS budget_rank
    FROM director_budgets
)
SELECT r.budget_rank, p.person_name, r.total_budget, r.movies
FROM ranked r
JOIN person p ON p.person_id = r.person_id
WHERE r.budget_rank <= 5
ORDER BY r.budget_rank;
-- Result:
--    budget_rank |   person_name    | total_budget | movies
--   -------------+------------------+--------------+--------
--              1 | Steven Spielberg |   1667500000 |     27
--              2 | Michael Bay      |   1410000000 |     12
--              3 | Peter Jackson    |   1293000000 |      9
--              4 | Ridley Scott     |   1290000000 |     16
--              5 | Bryan Singer     |   1159000000 |      8

-- Answer: the director in first position. The four others are displayed for
-- comparison.
