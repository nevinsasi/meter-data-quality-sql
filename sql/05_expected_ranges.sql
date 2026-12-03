-- 05_expected_ranges.sql
-- Expected range = mean plus or minus 2 standard deviations, using the 8am hour.

-- 1. Pooled: every day mixed together.
SELECT COUNT(*)                             AS n,
       ROUND(AVG(cnt), 1)                   AS mean,
       ROUND(STDDEV(cnt), 1)                AS sd,
       ROUND(AVG(cnt) - 2 * STDDEV(cnt), 1) AS lower_band,
       ROUND(AVG(cnt) + 2 * STDDEV(cnt), 1) AS upper_band
FROM rentals
WHERE hr = 8;
-- January to June: SD 230.3, band -40.4 to 880.6.
-- A negative lower bound is impossible for a count: the groups being mixed aren't comparable.

-- 2. Segmented by season and working day.
SELECT season, workingday,
       COUNT(*)                             AS n,
       ROUND(AVG(cnt), 1)                   AS mean,
       ROUND(STDDEV(cnt), 1)                AS sd,
       ROUND(AVG(cnt) - 2 * STDDEV(cnt), 1) AS lower_band,
       ROUND(AVG(cnt) + 2 * STDDEV(cnt), 1) AS upper_band
FROM rentals
WHERE hr = 8
GROUP BY season, workingday
ORDER BY season, workingday;
-- January to June: working-day SDs fall to about 100 to 110.
-- Summer (season 3) working days: 7 observations, band 562.2 to 693.5.
-- After loading July to December: 65 observations, band 488.1 to 870.7.
-- Same 8am hour, different verdict: an hour with 700 rentals is flagged under the
-- first band and normal under the second.

-- 3. Attach the benchmark to each row without collapsing the rows.
SELECT dteday, hr, season, workingday, cnt,
       ROUND(AVG(cnt) OVER (PARTITION BY season, workingday, hr), 1)        AS benchmark,
       cnt - ROUND(AVG(cnt) OVER (PARTITION BY season, workingday, hr), 1)  AS vs_benchmark
FROM rentals
WHERE hr = 8 AND season = 3 AND workingday = 1
ORDER BY dteday;
