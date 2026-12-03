-- 03_usage_from_cumulative.sql
-- Build a synthetic cumulative meter (fleet_odometer), plant one data-entry typo,
-- then turn the cumulative readings back into per-hour usage.

-- 1. Add the meter column.
ALTER TABLE rentals ADD COLUMN fleet_odometer bigint;

-- 2. Fill it with a running total of rentals, so it only ever climbs, like an odometer.
--    Run after each load: the IS NULL condition means only new rows are filled,
--    so readings that already exist (including the typo) are left alone.
UPDATE rentals r
SET fleet_odometer = t.running
FROM (
  SELECT instant, SUM(cnt) OVER (ORDER BY dteday, hr) AS running
  FROM rentals
) t
WHERE r.instant = t.instant
  AND r.fleet_odometer IS NULL;

-- 3. Plant one typo: 48,000 too high on 14 March 2012 at hour 14.
--    Preview first, then update. Run the UPDATE once only.
SELECT dteday, hr, fleet_odometer
FROM rentals
WHERE dteday = '2012-03-14' AND hr = 14;

UPDATE rentals
SET fleet_odometer = fleet_odometer + 48000
WHERE dteday = '2012-03-14' AND hr = 14;

-- 4. Usage = this reading minus the previous one.
--    LAG runs over the whole table inside the CTE, then we filter,
--    so the first row of the filtered window still has a previous reading.
WITH usage AS (
  SELECT dteday, hr, cnt, fleet_odometer,
         fleet_odometer - LAG(fleet_odometer) OVER (ORDER BY dteday, hr) AS usage
  FROM rentals
)
SELECT *
FROM usage
WHERE dteday = '2012-03-14' AND hr BETWEEN 12 AND 16
ORDER BY hr;
-- Expected usage: 267, 254, 48224, -47717, 356.
-- One bad reading corrupts two hours, but 48224 + (-47717) = 507 = 224 + 283,
-- so the total over the period is still right.

-- 5. Find bad readings without knowing where they are:
--    usage can't be negative, and no hour in 2012 had more than 1,000 rentals.
WITH usage AS (
  SELECT dteday, hr,
         fleet_odometer - LAG(fleet_odometer) OVER (ORDER BY dteday, hr) AS usage
  FROM rentals
)
SELECT *
FROM usage
WHERE usage < 0 OR usage > 1000
ORDER BY dteday, hr;
