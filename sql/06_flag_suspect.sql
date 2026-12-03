-- 06_flag_suspect.sql
-- Flag readings whose derived usage is impossible, then keep them out of the numbers.

-- 1. Add the flag.
ALTER TABLE rentals ADD COLUMN is_suspect boolean NOT NULL DEFAULT false;

-- 2. Preview which rows would be flagged.
WITH usage AS (
  SELECT instant, dteday, hr,
         fleet_odometer - LAG(fleet_odometer) OVER (ORDER BY dteday, hr) AS usage
  FROM rentals
)
SELECT *
FROM usage
WHERE usage < 0 OR usage > 1000;

-- 3. Set the flag on those rows.
UPDATE rentals r
SET is_suspect = true
FROM (
  SELECT instant,
         fleet_odometer - LAG(fleet_odometer) OVER (ORDER BY dteday, hr) AS usage
  FROM rentals
) u
WHERE r.instant = u.instant
  AND (u.usage < 0 OR u.usage > 1000);
-- Flags 14 March 2012, hours 14 and 15.

-- 4. Use the flag: null out usage derived from untrusted readings.
WITH usage AS (
  SELECT dteday, hr, is_suspect,
         fleet_odometer - LAG(fleet_odometer) OVER (ORDER BY dteday, hr) AS raw_usage
  FROM rentals
)
SELECT dteday, hr, raw_usage,
       CASE WHEN is_suspect THEN NULL ELSE raw_usage END AS clean_usage
FROM usage
WHERE dteday = '2012-03-14' AND hr BETWEEN 12 AND 16
ORDER BY hr;
