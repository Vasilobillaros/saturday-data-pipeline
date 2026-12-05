-- Create the Gold star-schema tables. This script creates tables only.
-- First create the layer databases, then run this script in DBeaver.
-- The gold-star-schema notebook loads and replaces the data in these tables.
-- InnoDB supports the notebook's transaction across the full Gold refresh.

USE gld_flightdelays;

-- One row per calendar date used by either fact table.
CREATE TABLE IF NOT EXISTS dim_date (
    date_key INT NOT NULL,
    full_date DATE NOT NULL,
    calendar_year SMALLINT NOT NULL,
    quarter_number TINYINT NOT NULL,
    month_number TINYINT NOT NULL,
    month_name VARCHAR(9) NOT NULL,
    day_of_month TINYINT NOT NULL,
    weekday_number TINYINT NOT NULL,
    weekday_name VARCHAR(9) NOT NULL,
    is_weekend TINYINT NOT NULL,
    PRIMARY KEY (date_key),
    UNIQUE KEY uq_dim_date_full_date (full_date)
) ENGINE=InnoDB;

-- Descriptive airline attributes. Airline-level totals remain outside this dimension.
CREATE TABLE IF NOT EXISTS dim_airline (
    airline_key INT NOT NULL AUTO_INCREMENT,
    airline_code VARCHAR(16) NOT NULL,
    airline_name TEXT,
    PRIMARY KEY (airline_key),
    UNIQUE KEY uq_dim_airline_code (airline_code)
) ENGINE=InnoDB;

-- Descriptive airport attributes. Departure/arrival totals remain outside this dimension.
CREATE TABLE IF NOT EXISTS dim_airport (
    airport_key INT NOT NULL AUTO_INCREMENT,
    iata_code VARCHAR(3) NOT NULL,
    icao_code VARCHAR(4),
    airport_name TEXT,
    city TEXT,
    state VARCHAR(100),
    latitude DECIMAL(10, 6),
    longitude DECIMAL(10, 6),
    elevation_ft INT,
    airport_type VARCHAR(64),
    PRIMARY KEY (airport_key),
    UNIQUE KEY uq_dim_airport_iata_code (iata_code)
) ENGINE=InnoDB;

-- One row per record in flights_sample. Origin and destination use roles of dim_airport.
CREATE TABLE IF NOT EXISTS fact_flight_sample (
    flight_fact_key BIGINT NOT NULL AUTO_INCREMENT,
    date_key INT NOT NULL,
    airline_key INT NOT NULL,
    origin_airport_key INT NOT NULL,
    destination_airport_key INT NOT NULL,
    flight_number VARCHAR(32),
    tail_number VARCHAR(32),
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
    _ingested_at DATETIME,
    PRIMARY KEY (flight_fact_key),
    KEY ix_fact_flight_sample_date (date_key),
    KEY ix_fact_flight_sample_airline (airline_key),
    KEY ix_fact_flight_sample_origin (origin_airport_key),
    KEY ix_fact_flight_sample_destination (destination_airport_key),
    CONSTRAINT fk_fact_flight_sample_date
        FOREIGN KEY (date_key) REFERENCES dim_date (date_key),
    CONSTRAINT fk_fact_flight_sample_airline
        FOREIGN KEY (airline_key) REFERENCES dim_airline (airline_key),
    CONSTRAINT fk_fact_flight_sample_origin
        FOREIGN KEY (origin_airport_key) REFERENCES dim_airport (airport_key),
    CONSTRAINT fk_fact_flight_sample_destination
        FOREIGN KEY (destination_airport_key) REFERENCES dim_airport (airport_key)
) ENGINE=InnoDB;

-- One row per airport per calendar date, from daily_airport_stats.
CREATE TABLE IF NOT EXISTS fact_airport_daily (
    airport_daily_fact_key BIGINT NOT NULL AUTO_INCREMENT,
    date_key INT NOT NULL,
    airport_key INT NOT NULL,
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
    _ingested_at DATETIME,
    PRIMARY KEY (airport_daily_fact_key),
    UNIQUE KEY uq_fact_airport_daily_date_airport (date_key, airport_key),
    CONSTRAINT fk_fact_airport_daily_date
        FOREIGN KEY (date_key) REFERENCES dim_date (date_key),
    CONSTRAINT fk_fact_airport_daily_airport
        FOREIGN KEY (airport_key) REFERENCES dim_airport (airport_key)
) ENGINE=InnoDB;
