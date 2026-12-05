-- Create the empty, typed Silver tables. This script does not copy or transform data.
-- First create the layer databases with create-database.sql, then run this script in DBeaver.
-- The silver-type-validation notebook later loads the rows into these tables.
-- Each table retains _source_file and _ingested_at so rows can be traced to Bronze.
-- TEXT/VARCHAR store text, integer types store whole numbers, DECIMAL stores exact fractions,
-- and DATE/DATETIME store calendar dates and timestamps.
-- IF NOT EXISTS makes this script safe to rerun, but it does not change existing table definitions.
-- InnoDB supports the transaction used by the notebook when it replaces Silver data.

USE slv_flightdelays;

-- Airline-level flight counts, rates, and date range from the Bronze airlines table.
CREATE TABLE IF NOT EXISTS airlines (
    airline_code VARCHAR(16),
    airline TEXT,
    flights BIGINT,
    on_time_arrival_rate DECIMAL(18, 6),
    cancel_rate DECIMAL(18, 6),
    first_flight_date DATE,
    last_flight_date DATE,
    _source_file TEXT,
    _ingested_at DATETIME
) ENGINE=InnoDB;

-- Airport identifiers, location details, and departure/arrival counts.
CREATE TABLE IF NOT EXISTS airports (
    iata_code VARCHAR(3),
    icao_code VARCHAR(4),
    airport_name TEXT,
    city TEXT,
    state VARCHAR(100),
    latitude DECIMAL(10, 6),
    longitude DECIMAL(10, 6),
    elevation_ft INT,
    airport_type VARCHAR(64),
    departures BIGINT,
    arrivals BIGINT,
    _source_file TEXT,
    _ingested_at DATETIME
) ENGINE=InnoDB;

-- Daily scheduled, cancellation, diversion, delay, and rate metrics for each airport.
CREATE TABLE IF NOT EXISTS daily_airport_stats (
    flight_date DATE,
    airport VARCHAR(3),
    departures_scheduled BIGINT,
    cancelled BIGINT,
    diverted BIGINT,
    dep_delay_mean DECIMAL(18, 6),
    dep_del15_rate DECIMAL(18, 6),
    arr_del15_rate DECIMAL(18, 6),
    weather_delay_minutes DECIMAL(18, 6),
    nas_delay_minutes DECIMAL(18, 6),
    carrier_delay_minutes DECIMAL(18, 6),
    late_aircraft_delay_minutes DECIMAL(18, 6),
    cancel_rate DECIMAL(18, 6),
    _source_file TEXT,
    _ingested_at DATETIME
) ENGINE=InnoDB;

-- Flight-level records from the Bronze flights_sample table.
-- Schedule and delay measurements are stored as typed whole-number fields.
CREATE TABLE IF NOT EXISTS flights_sample (
    flight_date DATE,
    `year` SMALLINT,
    `month` TINYINT,
    day_of_week TINYINT,
    airline_code VARCHAR(16),
    airline TEXT,
    tail_number VARCHAR(32),
    flight_number VARCHAR(32),
    origin VARCHAR(3),
    origin_city TEXT,
    origin_state VARCHAR(100),
    dest VARCHAR(3),
    dest_city TEXT,
    dest_state VARCHAR(100),
    sched_dep_time SMALLINT,
    dep_time SMALLINT,
    dep_delay INT,
    dep_del15 TINYINT,
    dep_time_block VARCHAR(32),
    taxi_out INT,
    wheels_off SMALLINT,
    wheels_on SMALLINT,
    taxi_in INT,
    sched_arr_time SMALLINT,
    arr_time SMALLINT,
    arr_delay INT,
    arr_del15 TINYINT,
    cancelled TINYINT,
    cancellation_code VARCHAR(8),
    cancellation_reason TEXT,
    diverted TINYINT,
    sched_elapsed_time INT,
    actual_elapsed_time INT,
    air_time INT,
    distance INT,
    carrier_delay INT,
    weather_delay INT,
    nas_delay INT,
    security_delay INT,
    late_aircraft_delay INT,
    _source_file TEXT,
    _ingested_at DATETIME
) ENGINE=InnoDB;
