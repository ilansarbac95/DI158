-- =====================================================================
-- Exercises XP: Introduction to SQL Subqueries (Olympic data)
-- The same script runs on SQLite (olympics.db) and on PostgreSQL.
-- On PostgreSQL, first run:  SET search_path TO olympics, public;
--
-- Points found in the data before writing the queries:
--   * medal 'NA' (id 4) means "no medal": it must not be counted as a medal
--   * height = 0 means "unknown" (28,093 of the 128,854 people)
--   * 1,565 people are linked to more than one region
--   * region 'Singapore' has two codes, so regions are grouped by name
--   * 7 medal rows are exact repetitions (sailing 1900, or two athletes with
--     the same name); they are kept, because the effect is negligible
-- =====================================================================

-- Indexes: the correlated subqueries look for rows by these columns
CREATE INDEX IF NOT EXISTS idx_ce_competitor ON competitor_event (competitor_id, medal_id);
CREATE INDEX IF NOT EXISTS idx_gc_person ON games_competitor (person_id);
CREATE INDEX IF NOT EXISTS idx_pr_person ON person_region (person_id);

DROP TABLE IF EXISTS temp_medal_count;
DROP TABLE IF EXISTS temp_competitor_medals;
DROP TABLE IF EXISTS temp_region_height;
DROP TABLE IF EXISTS temp_person;
DROP TABLE IF EXISTS temp_multi_event;
DROP TABLE IF EXISTS temp_seasons;


-- =====================================================================
-- EXERCISE 1: COMPLEX SUBQUERY ANALYSIS
-- =====================================================================

-- ---------------------------------------------------------------------
-- Task 1. Average age of the medal winners, by type of medal.
-- Correlated subquery: the inner query uses m.id from the outer query.
-- Each competitor counts once per Games and per type of medal.
-- ---------------------------------------------------------------------
SELECT m.medal_name,
       (SELECT ROUND(AVG(gc.age), 2)
        FROM games_competitor gc
        WHERE EXISTS (SELECT 1
                      FROM competitor_event ce
                      WHERE ce.competitor_id = gc.id
                        AND ce.medal_id = m.id)) AS average_age
FROM medal m
WHERE m.medal_name <> 'NA'
ORDER BY m.id;
-- Result:
--   medal_name | average_age
--   -----------+------------
--   Gold       | 26.02
--   Silver     | 26.01
--   Bronze     | 25.89

-- ---------------------------------------------------------------------
-- Task 2. Top 5 regions by number of unique competitors who took part
-- in more than 3 different events (all Games together).
-- ---------------------------------------------------------------------
SELECT nr.region_name,
       COUNT(DISTINCT pr.person_id) AS competitors
FROM person_region pr
JOIN noc_region nr ON nr.id = pr.region_id
WHERE pr.person_id IN (SELECT events.person_id
                       FROM (SELECT gc.person_id,
                                    COUNT(DISTINCT ce.event_id) AS event_count
                             FROM games_competitor gc
                             JOIN competitor_event ce ON ce.competitor_id = gc.id
                             GROUP BY gc.person_id) AS events
                       WHERE events.event_count > 3)
GROUP BY nr.region_name
ORDER BY competitors DESC, nr.region_name
LIMIT 5;
-- Result:
--   region_name | competitors
--   ------------+------------
--   USA         | 524
--   France      | 349
--   Canada      | 295
--   UK          | 267
--   Italy       | 256

-- ---------------------------------------------------------------------
-- Task 3. Temporary table with the total number of medals of each
-- competitor, then only those with more than 2 medals.
-- ---------------------------------------------------------------------
CREATE TEMPORARY TABLE temp_medal_count AS
SELECT medals.person_id,
       COUNT(*) AS total_medals
FROM (SELECT gc.person_id
      FROM games_competitor gc
      JOIN competitor_event ce ON ce.competitor_id = gc.id
      WHERE ce.medal_id IN (SELECT id FROM medal WHERE medal_name <> 'NA')) AS medals
GROUP BY medals.person_id;

-- Number of competitors with more than 2 medals
SELECT COUNT(*) AS competitors_with_more_than_2_medals
FROM temp_medal_count
WHERE total_medals > 2;
-- Result:
--   competitors_with_more_than_2_medals
--   -----------------------------------
--   2353

-- The first 10 (remove LIMIT to see all of them)
SELECT p.full_name, t.total_medals
FROM temp_medal_count t
JOIN person p ON p.id = t.person_id
WHERE t.total_medals > 2
ORDER BY t.total_medals DESC, p.full_name
LIMIT 10;
-- Result:
--   full_name                            | total_medals
--   -------------------------------------+-------------
--   Michael Fred Phelps, II              | 28
--   Larysa Semenivna Latynina (Diriy-)   | 18
--   Nikolay Yefimovich Andrianov         | 15
--   Borys Anfiyanovych Shakhlin          | 13
--   Edoardo Mangiarotti                  | 13
--   Ole Einar Bjrndalen                  | 13
--   Takashi Ono                          | 13
--   Aleksey Yuryevich Nemov              | 12
--   Birgit Fischer-Schmidt               | 12
--   Dara Grace Torres (-Hoffman, -Minas) | 12

-- ---------------------------------------------------------------------
-- Task 4. DELETE with a subquery: remove the competitors without a medal
-- from a temporary table. The original tables are not modified.
-- ---------------------------------------------------------------------
CREATE TEMPORARY TABLE temp_competitor_medals AS
SELECT DISTINCT gc.person_id
FROM games_competitor gc;

-- Before the DELETE
SELECT COUNT(*) AS competitors_before FROM temp_competitor_medals;
-- Result:
--   competitors_before
--   ------------------
--   128854

DELETE FROM temp_competitor_medals
WHERE person_id NOT IN (SELECT gc.person_id
                        FROM games_competitor gc
                        JOIN competitor_event ce ON ce.competitor_id = gc.id
                        JOIN medal m ON m.id = ce.medal_id
                        WHERE m.medal_name <> 'NA');

-- After the DELETE: only the medal winners remain
SELECT COUNT(*) AS competitors_after FROM temp_competitor_medals;
-- Result:
--   competitors_after
--   -----------------
--   27439


-- =====================================================================
-- EXERCISE 2: ADVANCED DATA MANIPULATION AND OPTIMIZATION
-- =====================================================================

-- ---------------------------------------------------------------------
-- Task 1. UPDATE the heights with the average height of the region.
-- Choice: only the unknown heights (0) are replaced, because replacing
-- the real heights would destroy correct data. The UPDATE is done on a
-- temporary copy, so the original table person stays intact.
-- Optimization: the average of each region is calculated once, and not
-- again for each of the 28,093 people.
-- ---------------------------------------------------------------------
CREATE TEMPORARY TABLE temp_region_height AS
SELECT pr.region_id, AVG(p.height) AS average_height
FROM person p
JOIN person_region pr ON pr.person_id = p.id
WHERE p.height > 0
GROUP BY pr.region_id;

CREATE TEMPORARY TABLE temp_person AS
SELECT id, full_name, height FROM person;

UPDATE temp_person
SET height = (SELECT ROUND(AVG(rh.average_height))
              FROM person_region pr
              JOIN temp_region_height rh ON rh.region_id = pr.region_id
              WHERE pr.person_id = temp_person.id)   -- correlated subquery
WHERE height = 0
  AND EXISTS (SELECT 1
              FROM person_region pr
              JOIN temp_region_height rh ON rh.region_id = pr.region_id
              WHERE pr.person_id = temp_person.id);

-- Unknown heights and average height, before and after
SELECT 'before' AS step,
       (SELECT COUNT(*) FROM person WHERE height = 0) AS unknown_heights,
       (SELECT ROUND(AVG(height), 2) FROM person WHERE height > 0) AS average_known_height
UNION ALL
SELECT 'after',
       (SELECT COUNT(*) FROM temp_person WHERE height = 0),
       (SELECT ROUND(AVG(height), 2) FROM temp_person WHERE height > 0);
-- Result:
--   step   | unknown_heights | average_known_height
--   -------+-----------------+---------------------
--   before | 28093           | 176.33
--   after  | 2               | 176.47

-- Some updated competitors
SELECT t.id, t.full_name, p.height AS old_height, t.height AS new_height
FROM temp_person t
JOIN person p ON p.id = t.id
WHERE p.height = 0 AND t.height > 0
ORDER BY t.id
LIMIT 5;
-- Result:
--   id | full_name                        | old_height | new_height
--   ---+----------------------------------+------------+-----------
--   3  | Gunnar Nielsen Aaby              | 0          | 179
--   4  | Edgar Lindenau Aabye             | 0          | 179
--   10 | Einar Ferdinand 'Einari'' Aalto' | 0          | 177
--   15 | Arvo Ossian Aaltonen             | 0          | 177
--   19 | Win Valdemar Aaltonen            | 0          | 177

-- ---------------------------------------------------------------------
-- Task 2. INSERT into a temporary table the competitors with more than
-- one event in the same Games, with their number of events.
-- ---------------------------------------------------------------------
CREATE TEMPORARY TABLE temp_multi_event (
    person_id INTEGER,
    games_id INTEGER,
    total_events INTEGER
);

INSERT INTO temp_multi_event (person_id, games_id, total_events)
SELECT gc.person_id, gc.games_id, counts.total_events
FROM games_competitor gc
JOIN (SELECT ce.competitor_id, COUNT(DISTINCT ce.event_id) AS total_events
      FROM competitor_event ce
      WHERE ce.competitor_id IN (SELECT competitor_id
                                 FROM competitor_event
                                 GROUP BY competitor_id
                                 HAVING COUNT(DISTINCT event_id) > 1)
      GROUP BY ce.competitor_id) AS counts ON counts.competitor_id = gc.id;

-- Number of rows inserted
SELECT COUNT(*) AS rows_inserted, COUNT(DISTINCT person_id) AS competitors
FROM temp_multi_event;
-- Result:
--   rows_inserted | competitors
--   --------------+------------
--   45458         | 33145

-- The highest numbers of events in the same Games
SELECT p.full_name, g.games_name, t.total_events
FROM temp_multi_event t
JOIN person p ON p.id = t.person_id
JOIN games g ON g.id = t.games_id
ORDER BY t.total_events DESC, p.full_name, g.games_name
LIMIT 5;
-- Result:
--   full_name                                  | games_name  | total_events
--   -------------------------------------------+-------------+-------------
--   Willis Augustus Lee, Jr.                   | 1920 Summer | 15
--   Lloyd Spencer Spooner                      | 1920 Summer | 13
--   Carl Schuhmann                             | 1896 Summer | 12
--   Marie Joseph "Raoul"" le Borgne de Boigne" | 1906 Summer | 12
--   Maurice Faure                              | 1906 Summer | 12

-- ---------------------------------------------------------------------
-- Task 3. Regions where the average number of medals per competitor is
-- greater than the overall average. Competitors without a medal count
-- as 0 (LEFT JOIN + COALESCE), otherwise the averages would be too high.
-- In team sports, each member of the team counts for one medal.
-- ---------------------------------------------------------------------

-- Overall average
SELECT ROUND(1.0 * (SELECT SUM(total_medals) FROM temp_medal_count)
             / (SELECT COUNT(DISTINCT person_id) FROM games_competitor), 4) AS overall_average;
-- Result:
--   overall_average
--   ---------------
--   0.3013

-- Regions above the overall average
SELECT region_medals.region_name,
       region_medals.competitors,
       ROUND(region_medals.average_medals, 3) AS average_medals
FROM (SELECT members.region_name,
             COUNT(*) AS competitors,
             AVG(1.0 * COALESCE(t.total_medals, 0)) AS average_medals
      FROM (SELECT DISTINCT nr.region_name, pr.person_id
            FROM person_region pr
            JOIN noc_region nr ON nr.id = pr.region_id) AS members
      LEFT JOIN temp_medal_count t ON t.person_id = members.person_id
      GROUP BY members.region_name) AS region_medals
WHERE region_medals.average_medals > (SELECT 1.0 * SUM(total_medals)
                                             / (SELECT COUNT(DISTINCT person_id) FROM games_competitor)
                                      FROM temp_medal_count)
ORDER BY region_medals.average_medals DESC, region_medals.region_name;
-- Result:
--   region_name            | competitors | average_medals
--   -----------------------+-------------+---------------
--   Unified Team           | 601         | 0.998
--   Soviet Union           | 2856        | 0.931
--   East Germany           | 1360        | 0.836
--   Australasia            | 51          | 0.686
--   USA                    | 9225        | 0.587
--   Russia                 | 2372        | 0.557
--   Germany                | 4763        | 0.503
--   Serbia                 | 229         | 0.467
--   Norway                 | 2216        | 0.467
--   Serbia and Montenegro  | 205         | 0.463
--   Jamaica                | 364         | 0.451
--   Hungary                | 2671        | 0.427
--   West Germany           | 1705        | 0.422
--   Sweden                 | 3781        | 0.406
--   Croatia                | 428         | 0.397
--   West Indies Federation | 13          | 0.385
--   Finland                | 2346        | 0.384
--   Pakistan               | 327         | 0.379
--   China                  | 2641        | 0.375
--   Romania                | 1744        | 0.369
--   Australia              | 3747        | 0.356
--   Netherlands            | 2926        | 0.353
--   Montenegro             | 55          | 0.345
--   Italy                  | 4654        | 0.344
--   UK                     | 5783        | 0.341
--   Yugoslavia             | 1226        | 0.339
--   France                 | 5198        | 0.324
--   Cuba                   | 1273        | 0.322
--   Denmark                | 1915        | 0.312

-- ---------------------------------------------------------------------
-- Task 4. Temporary table with the participation of each competitor by
-- season, then those who took part in both Summer and Winter Games.
-- ---------------------------------------------------------------------
CREATE TEMPORARY TABLE temp_seasons AS
SELECT gc.person_id, g.season, COUNT(*) AS games_count
FROM games_competitor gc
JOIN games g ON g.id = gc.games_id
GROUP BY gc.person_id, g.season;

-- Number of competitors in both seasons
SELECT COUNT(*) AS competitors_in_both_seasons
FROM temp_seasons s
WHERE s.season = 'Summer'
  AND s.person_id IN (SELECT person_id FROM temp_seasons WHERE season = 'Winter');
-- Result:
--   competitors_in_both_seasons
--   ---------------------------
--   158

-- The first 10, by total number of Games (remove LIMIT to see all of them)
SELECT p.full_name,
       s.games_count AS summer_games,
       (SELECT w.games_count
        FROM temp_seasons w
        WHERE w.person_id = s.person_id AND w.season = 'Winter') AS winter_games
FROM temp_seasons s
JOIN person p ON p.id = s.person_id
WHERE s.season = 'Summer'
  AND s.person_id IN (SELECT person_id FROM temp_seasons WHERE season = 'Winter')
ORDER BY s.games_count + (SELECT w.games_count
                         FROM temp_seasons w
                         WHERE w.person_id = s.person_id AND w.season = 'Winter') DESC,
         p.full_name
LIMIT 10;
-- Result:
--   full_name                       | summer_games | winter_games
--   --------------------------------+--------------+-------------
--   Seiko Hashimoto (-Ishizaki)     | 3            | 4
--   Clara Hughes                    | 3            | 3
--   Evgeniya Nikolova Radanova      | 1            | 5
--   Hayley Marie Wickenheiser       | 1            | 5
--   John Frederick Foster, Sr.      | 5            | 1
--   Kateina Neumannov               | 1            | 5
--   Terence "Terry"" McHugh"        | 4            | 2
--   Andra Hakli                     | 4            | 1
--   Christa Rothenburger-Luding     | 1            | 4
--   Christine Diane "Chris"" Witty" | 1            | 4
