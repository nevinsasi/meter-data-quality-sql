# Meter Data Quality and Anomaly Detection in SQL

**The question:** when a daily dashboard is fed by cumulative meter readings, how do you catch missing data and bad readings before they distort the numbers people act on?

## Overview

A SQL project that tests whether a dashboard's numbers can be trusted. It finds records that are missing, catches a reading that is wrong, and builds expected ranges that a dashboard can alert against without crying wolf.

| | |
|---|---|
| **Data** | 8,734 hourly bike rental records for 2012 from the public UCI Bike Sharing Dataset, plus a synthetic cumulative counter (`fleet_odometer`) that only ever climbs, like an odometer, with one planted typo |
| **Setup** | One PostgreSQL table in Supabase, loaded in two stages (January to June, then July to December) to simulate a nightly data refresh |
| **Checks** | Missing records, impossible readings, and expected ranges for alerts |
| **Tools** | Supabase, PostgreSQL (SQL) |

**What I found, in short:**
- **10 hourly records were missing.** Nine were hours with no rentals; one was an hour that never existed, the daylight saving changeover.
- **One typo created two impossible hourly figures** (48,224 and -47,717) but left the monthly total correct, so only daily reporting would show it.
- **One expected range for all days didn't work.** It produced a negative lower bound, impossible for a count, until the data was split by season and working day.
- **The same 8am reading could be "normal" or "alert"** depending only on how much history had been loaded.

---

## Why this project

A lot of operational reporting, such as water, energy and facilities dashboards, runs on readings that someone types in each day from a meter. The number on the dashboard is only as good as those readings. A missing day, a typo or an unfair comparison can trigger a false alert, or hide a real one.

Writing a query that returns a number is the easy part of SQL. The harder part is knowing whether to trust that number. That's the same habit I used in four years of finance work: checking that billed amounts matched contract terms, and investigating billing variances before invoices reached the client. Here I wanted to apply it in SQL, on data built to behave like the real thing: check what's missing, find what's wrong, and decide what "normal" should look like before raising an alert.

---

## Key findings

**1. Ten hourly records were missing, and they weren't all the same problem.**
I built the full expected timeline and compared it with what was actually stored. 10 of 4,368 expected hourly slots (January to June) were missing, all between 2am and 4am.
- Nine were genuinely zero-demand hours: the system writes no row when nothing happens.
- One, 11 March 2012 at hour 2, was the US daylight saving changeover, an hour that never existed.

![Missing hourly slots, January to June 2012](images/missing_hours.png)

**2. One bad reading corrupts two days, but not the month.**
I planted a data-entry typo in the cumulative counter at 14 March 2012, hour 14. It showed up as a jump of 48,224 followed by a reading of -47,717. The pair sums to 507, which is the true two-hour usage.

So one bad reading corrupts exactly two derived figures and leaves the monthly total correct. That's why daily dashboards surface this kind of error and monthly reporting never does.

![Usage derived from the cumulative counter around the planted typo](images/typo.png)

**3. A single expected range for every day doesn't work.**
Pooling all days together gave an expected range with a negative lower bound, which is impossible for a count. The cause was mixing groups that aren't comparable. Segmenting by season and business day cut the standard deviation from 230 to about 100 and produced a usable band.

**4. Expected ranges move as history grows.**
Loading the second half of the year changed the Summer weekday baseline for the 8am hour from 7 observations to 65. The expected band (mean plus or minus 2 standard deviations) moved from 562 to 694 out to 488 to 871.

An 8am hour with 700 rentals would be flagged under the first band and judged normal under the second, with nothing about that hour having changed. Baselines move as history grows, which makes any "days an issue has persisted" counter unreliable.

![Pooled versus segmented 8am ranges, and the Summer baseline before and after the second load](images/baseline.png)

---

## How it was built

**Data**
- Hourly bike rental records for calendar year 2012 from the public UCI Bike Sharing Dataset (Capital Bikeshare, Washington DC), with date, hour, weather, temperature, humidity, wind, season, public holiday and business day flags, and rental counts (registered, casual and total).
- I added a synthetic cumulative column, `fleet_odometer`, that only ever climbs, with one deliberate data-entry typo planted in it.

**Database**
- One table, `rentals`, later extended with an `is_suspect` flag.
- Loaded in two deliberate stages to simulate a nightly data refresh: 4,358 rows for January to June, then 4,376 rows for July to December (8,734 in total).

**Working rule:** every `UPDATE` was previewed as a `SELECT` first.

---

## SQL techniques used

| Technique | What I used it for |
|---|---|
| `CREATE TABLE` with explicit data types and a primary key | Setting up the `rentals` table |
| `ALTER TABLE ADD COLUMN`, `UPDATE ... WHERE` | Adding and setting the `is_suspect` flag |
| `COUNT`, filters, `IS NULL` | Checking row counts and blank values |
| `LAG() OVER (ORDER BY ...)` | Turning cumulative meter readings into per-period usage |
| Subqueries and CTEs (`WITH`) | Filtering on calculated columns |
| `generate_series` with `CROSS JOIN` and `LEFT JOIN` | Building the expected timeline and finding rows that were missing entirely |
| `GROUP BY` with `AVG` and `STDDEV` | Building expected ranges by hour, season and business day |
| `AVG() OVER (PARTITION BY ...)` | Attaching a benchmark to each row without collapsing it |
| `CASE` | Nulling out values derived from untrusted readings |

---

## Repository contents

```
data/
  rentals_2012_jan_jun.csv      stage 1 load (4,358 rows)
  rentals_2012_jul_dec.csv      stage 2 load (4,376 rows)
sql/
  01_create_table.sql           table definition
  02_load_checks.sql            row counts and blank-value checks after each load
  03_usage_from_cumulative.sql  synthetic meter, planted typo, usage with LAG
  04_missing_rows.sql           expected timeline vs actual rows
  05_expected_ranges.sql        pooled vs segmented ranges, per-row benchmark
  06_flag_suspect.sql           is_suspect flag and clean usage with CASE
images/                         query screenshots used in this README
README.md
```

To reproduce: run `01`, import the stage 1 CSV, run `02` to `05`, import the stage 2 CSV, run the running-total UPDATE in `03` again, then rerun `05` and `06`.

---

## Data source

The rental data comes from the **Bike Sharing Dataset** in the UCI Machine Learning Repository: hourly and daily rental counts from the Capital Bikeshare system in Washington DC for 2011 and 2012, with weather and seasonal information. This project uses the 2012 rows of `hour.csv` (8,734 hours).

- Dataset page: https://archive.ics.uci.edu/dataset/275/bike-sharing-dataset
- Licence: Creative Commons Attribution 4.0 International (CC BY 4.0), as stated on the UCI dataset page.
- Dataset citation: Fanaee-T, H. (2013). Bike Sharing [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5W894
- Original publication, as requested in the dataset's Readme: Fanaee-T, Hadi, and Gama, Joao, "Event labeling combining ensemble detectors and background knowledge", Progress in Artificial Intelligence (2013), pp. 1-15, Springer Berlin Heidelberg. https://doi.org/10.1007/s13748-013-0040-3

**Notes:**
- The `fleet_odometer` cumulative column and the typo planted in it are synthetic. I added them to test checks on cumulative readings. They are not part of the UCI data.
- "Summer" in the findings means season code 3, which covers 21 June to 22 September 2012 in this data.

---

## What I'd do next

Connect a Power BI or Tableau dashboard to this database to show hourly usage against its expected band, with suspect readings marked. The checks in this project only help if the person reading the dashboard can see them: a manager should be able to tell at a glance whether a spike is a real change in demand or a problem with the data.
