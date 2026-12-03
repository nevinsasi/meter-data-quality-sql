-- 01_create_table.sql
-- One table holding the 2012 hourly rows of the UCI Bike Sharing Dataset (hour.csv).
-- Column names match the CSV headers exactly so the file can be imported directly.

CREATE TABLE rentals (
  instant    integer PRIMARY KEY,   -- row id from the source file
  dteday     date NOT NULL,         -- calendar date
  season     smallint,              -- 1 to 4 (3 = 21 June to 22 September in 2012)
  yr         smallint,              -- 0 = 2011, 1 = 2012
  mnth       smallint,              -- month 1 to 12
  hr         smallint,              -- hour 0 to 23
  holiday    smallint,              -- 1 = public holiday
  weekday    smallint,              -- day of week 0 to 6
  workingday smallint,              -- 1 = neither weekend nor holiday
  weathersit smallint,              -- weather category 1 to 4
  temp       numeric,               -- normalised temperature
  atemp      numeric,               -- normalised "feels like" temperature
  hum        numeric,               -- normalised humidity
  windspeed  numeric,               -- normalised wind speed
  casual     integer,               -- rentals by casual users
  registered integer,               -- rentals by registered members
  cnt        integer                -- total rentals (casual + registered)
);
