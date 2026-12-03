-- 04_missing_rows.sql
-- Build the timeline that SHOULD exist (every day x every hour), then find the
-- slots with no row at all. Pairing dates with the numbers 0 to 23 means a
-- daylight saving change can't hide an hour.

WITH days AS (
  SELECT d::date AS dteday
  FROM generate_series(date '2012-01-01', date '2012-06-30', interval '1 day') AS d
),
hours AS (
  SELECT h AS hr
  FROM generate_series(0, 23) AS h
),
expected AS (
  SELECT dteday, hr
  FROM days CROSS JOIN hours          -- 182 days x 24 hours = 4,368 slots
)
SELECT e.dteday, e.hr
FROM expected e
LEFT JOIN rentals r
  ON r.dteday = e.dteday AND r.hr = e.hr
WHERE r.instant IS NULL               -- no matching row
ORDER BY e.dteday, e.hr;

-- Result: 10 missing slots, all between 2am and 4am.
-- Nine are hours with no rentals (the source writes no row when nothing happens).
-- One, 11 March 2012 hour 2, is the US daylight saving changeover: that hour never existed.
