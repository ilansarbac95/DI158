-- Daily challenge: Olympic Data Exploration (PostgreSQL, schema olympics)
-- First run:  SET search_path TO olympics, public;
--
-- Medal 'NA' means "no medal", so it is always excluded.
-- In team events, each member of the team counts for one medal.

DROP TABLE IF EXISTS temp_season_medals;
DROP TABLE IF EXISTS temp_two_sports;
DROP TABLE IF EXISTS temp_no_medal;

-- =====================================================================
-- EXERCISE 1: DETAILED MEDAL ANALYSIS
-- =====================================================================

-- Task 1. Competitors with medals in both Summer and Winter Games
CREATE TEMPORARY TABLE temp_season_medals AS
SELECT gc.person_id,
       SUM(CASE WHEN g.season = 'Summer' THEN 1 ELSE 0 END) AS summer_medals,
       SUM(CASE WHEN g.season = 'Winter' THEN 1 ELSE 0 END) AS winter_medals
FROM competitor_event ce
JOIN games_competitor gc ON gc.id = ce.competitor_id
JOIN games g ON g.id = gc.games_id
WHERE ce.medal_id IN (SELECT id FROM medal WHERE medal_name <> 'NA')
GROUP BY gc.person_id
HAVING COUNT(DISTINCT g.season) = 2;

SELECT p.full_name, t.summer_medals, t.winter_medals
FROM temp_season_medals t
JOIN person p ON p.id = t.person_id
ORDER BY t.summer_medals + t.winter_medals DESC, p.full_name;
-- Result:
--                    full_name                  | summer_medals | winter_medals
--   --------------------------------------------+---------------+---------------
--    Clara Hughes                               |             2 |             4
--    Christa Rothenburger-Luding                |             1 |             4
--    Gillis Emanuel Grafstrm                    |             1 |             3
--    Lauryn Chenet Williams                     |             2 |             1
--    Edward Patrick Francis \"Eddie\"\" Eagan\" |             1 |             1
--    Frank Allan Synnott                        |             1 |             1
--    Herbert John \"Herb\"\" Drury\"            |             1 |             1
--    Jacob Tullin Thams                         |             1 |             1
--    Ludovika Antje Margareta Jakobsson-Eilers  |             1 |             1
--    Walter Andreas Jakobsson                   |             1 |             1

-- Task 2. Competitors with medals in exactly two different sports
CREATE TEMPORARY TABLE temp_two_sports AS
SELECT gc.person_id,
       COUNT(*) AS total_medals,
       STRING_AGG(DISTINCT s.sport_name, ', ') AS sports
FROM competitor_event ce
JOIN games_competitor gc ON gc.id = ce.competitor_id
JOIN event e ON e.id = ce.event_id
JOIN sport s ON s.id = e.sport_id
WHERE ce.medal_id IN (SELECT id FROM medal WHERE medal_name <> 'NA')
GROUP BY gc.person_id
HAVING COUNT(DISTINCT e.sport_id) = 2;

SELECT COUNT(*) AS competitors_with_two_sports FROM temp_two_sports;
-- Result:
--    competitors_with_two_sports
--   -----------------------------
--                             79

-- Top 3 by total number of medals. The subquery keeps the three highest
-- totals, so equal competitors are all displayed.
SELECT p.full_name, t.sports, t.total_medals
FROM temp_two_sports t
JOIN person p ON p.id = t.person_id
WHERE t.total_medals >= (SELECT MIN(best.total_medals)
                         FROM (SELECT total_medals
                               FROM temp_two_sports
                               ORDER BY total_medals DESC
                               LIMIT 3) AS best)
ORDER BY t.total_medals DESC, p.full_name;
-- Result:
--                   full_name                |                sports                 | total_medals
--   -----------------------------------------+---------------------------------------+--------------
--    Eric Otto Valdemar Lemming              | Athletics, Tug-Of-War                 |            7
--    Clara Hughes                            | Cycling, Speed Skating                |            6
--    Johan Hagbart Pedersen Grttumsbraaten   | Cross Country Skiing, Nordic Combined |            6
--    John Arthur Jarvis                      | Swimming, Water Polo                  |            6
--    Peter Johann \"Johnny\"\" Weissmuller\" | Swimming, Water Polo                  |            6


-- =====================================================================
-- EXERCISE 2: REGION AND COMPETITOR PERFORMANCE
-- =====================================================================

-- Task 1. For each competitor, the subquery finds the event where he or she
-- won the most medals. The regions are then ranked by the sum of these best
-- results.
SELECT members.region_name,
       SUM(best_event.medals) AS total_medals,
       MAX(best_event.medals) AS best_single_event
FROM (SELECT person_id, MAX(medals) AS medals
      FROM (SELECT gc.person_id, ce.event_id, COUNT(*) AS medals
            FROM competitor_event ce
            JOIN games_competitor gc ON gc.id = ce.competitor_id
            WHERE ce.medal_id IN (SELECT id FROM medal WHERE medal_name <> 'NA')
            GROUP BY gc.person_id, ce.event_id) AS medals_per_event
      GROUP BY person_id) AS best_event
JOIN (SELECT DISTINCT pr.person_id, nr.region_name
      FROM person_region pr
      JOIN noc_region nr ON nr.id = pr.region_id) AS members ON members.person_id = best_event.person_id
GROUP BY members.region_name
ORDER BY total_medals DESC
LIMIT 5;
-- Result:
--    region_name  | total_medals | best_single_event
--   --------------+--------------+-------------------
--    USA          |         4355 |                 5
--    Soviet Union |         2216 |                 4
--    Germany      |         1987 |                 6
--    UK           |         1715 |                 4
--    France       |         1412 |                 4

-- Task 2. More than three Olympic Games, but no medal
CREATE TEMPORARY TABLE temp_no_medal AS
SELECT gc.person_id, COUNT(DISTINCT gc.games_id) AS games_count
FROM games_competitor gc
WHERE gc.person_id NOT IN (SELECT gc2.person_id
                           FROM games_competitor gc2
                           JOIN competitor_event ce ON ce.competitor_id = gc2.id
                           JOIN medal m ON m.id = ce.medal_id
                           WHERE m.medal_name <> 'NA')
GROUP BY gc.person_id
HAVING COUNT(DISTINCT gc.games_id) > 3;

SELECT COUNT(*) AS competitors FROM temp_no_medal;
-- Result:
--    competitors
--   -------------
--           1181

-- The first 15 (remove LIMIT to display all of them)
SELECT p.full_name, t.games_count
FROM temp_no_medal t
JOIN person p ON p.id = t.person_id
ORDER BY t.games_count DESC, p.full_name
LIMIT 15;
-- Result:
--                         full_name                      | games_count
--   -----------------------------------------------------+-------------
--    Franois Jacques Marie Grard \"Frans\"\" Lafortune\" |           7
--    Jean-Michel Jacques Georges Hubert Saive            |           7
--    Jess ngel Garca Bragado                             |           7
--    Joo Filipe Gaspar Rodrigues                         |           7
--    Kerstin Ullasdotter Palm                            |           7
--    Lars-Erik Jrgen Persson                             |           7
--    Segun Moses Toriola                                 |           7
--    Tinne Eva Caroline Wilhelmsson-Silfvn               |           7
--    Agathi \"Agi\"\" Kasoumi\"                          |           6
--    Aida Gabriella Mohamed                              |           6
--    Alfred Eder                                         |           6
--    Anna Orlova                                         |           6
--    Carl-Erik Mauritz Eriksson                          |           6
--    Christilot Hanson-Boylen                            |           6
--    Colin Victor Coates                                 |           6
