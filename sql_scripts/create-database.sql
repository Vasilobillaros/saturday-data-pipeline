-- run the following three create statements one by one to create the databases for the flight delays project
CREATE DATABASE stg_flightdelays;
CREATE DATABASE slv_flightdelays;
CREATE DATABASE gld_flightdelays;

-- run the following select statement to verify that the databases were created successfully
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name LIKE '%flightdelays'
ORDER BY schema_name;
