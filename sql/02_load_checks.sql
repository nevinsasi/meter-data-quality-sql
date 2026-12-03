-- 02_load_checks.sql
-- Data is loaded in two stages to simulate a nightly refresh:
--   stage 1: data/rentals_2012_jan_jun.csv  (expected 4,358 rows)
--   stage 2: data/rentals_2012_jul_dec.csv  (expected 4,376 rows, 8,734 in total)
-- Run these after each import.

-- How many rows, and which dates do they cover?
SELECT COUNT(*) AS total_rows,
       MIN(dteday) AS first_day,
       MAX(dteday) AS last_day
FROM rentals;

-- Any blank values in the fields the analysis depends on?
SELECT COUNT(*) FILTER (WHERE cnt IS NULL)        AS blank_cnt,
       COUNT(*) FILTER (WHERE dteday IS NULL)     AS blank_date,
       COUNT(*) FILTER (WHERE season IS NULL)     AS blank_season,
       COUNT(*) FILTER (WHERE workingday IS NULL) AS blank_workingday
FROM rentals;

-- Does casual + registered always equal the total?
SELECT COUNT(*) AS rows_where_parts_do_not_add_up
FROM rentals
WHERE casual + registered <> cnt;
