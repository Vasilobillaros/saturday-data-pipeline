# Saturday Data Pipeline

A learning project for building a data pipeline with a medallion architecture. The repository downloads US flight delays and cancellations data from Kaggle, loads it into Bronze, validates and types the data into Silver, and builds a star schema in Gold for reporting.

**Author:** Vasilis Panagopoulos

## Project Goal

The goal is to practice data engineering concepts end to end, including data ingestion, transformation, data modeling, and visualization.

The pipeline uses three layers:

| Layer | Purpose |
| --- | --- |
| **Bronze** | Act as the raw landing layer: keep source CSV field values as text, without cleansing or business transformations, and add only two metadata columns: `_source_file` and `_ingested_at`. |
| **Silver** | Validate and type selected fields while preserving source columns and metadata. No derived columns or row filtering are part of this step. |
| **Gold** | Provide a star schema of facts and dimensions for reporting and business intelligence. |

The Gold layer is designed for analysis in tools such as Power BI or Tableau. The `extract.ipynb` notebook loads CSV data into Bronze, `silver-type-validation.ipynb` performs the Silver validation and type conversions, and `gold-star-schema.ipynb` builds the reporting model in Python.

## Dataset

This project uses the [US Flight Delays and Cancellations 2025–2026](https://www.kaggle.com/datasets/samuelpombourcq/us-flight-delays-and-cancellations-2025-2026) dataset hosted on Kaggle. The `kagglehub` package downloads the latest version of the dataset.

If Kaggle requests authentication, create a Kaggle account and configure Kaggle API credentials before running the download notebook.

## Prerequisites

- Python 3.12 or newer
- Jupyter Notebook or JupyterLab
- Git
- MySQL
- A Kaggle account if required for dataset access

## Installation

1. Clone the repository:

   ```bash
   git clone https://github.com/Vasilobillaros/saturday-data-pipeline.git
   cd saturday-data-pipeline
   ```

2. Create and activate a virtual environment:

   **Windows (Miniconda Prompt):**

   ```bat
   conda create --name saturday-data-pipeline python=3.12
   conda activate saturday-data-pipeline
   ```

   After activation, your terminal prompt should show the active environment name, such as `(saturday-data-pipeline)`.

3. Install Jupyter and all Python packages used by the notebooks:

   ```bash
   python -m pip install --upgrade pip
   python -m pip install jupyter ipykernel kagglehub pandas sqlalchemy pymysql
   ```

4. Register the virtual environment as a Jupyter kernel:

   ```bash
   python -m ipykernel install --user --name saturday-data-pipeline
   ```

## MySQL Setup

The project uses MySQL on `localhost:3306`. In DBeaver, run the three `CREATE DATABASE` statements in [`sql_scripts/create-database.sql`](./sql_scripts/create-database.sql) once to create one database for each medallion layer:

```sql
CREATE DATABASE stg_flightdelays;
CREATE DATABASE slv_flightdelays;
CREATE DATABASE gld_flightdelays;
```

MySQL treats a schema as a database. `stg_flightdelays` is the Bronze database, `slv_flightdelays` stores its typed Silver tables, and `gld_flightdelays` stores the reporting star schema. Bronze and Silver tables use the CSV filename without its extension (for example, `airlines` for `airlines.csv`). The database create statements are intended to be run once; they do not use `IF NOT EXISTS`.

To verify that all three databases exist and list their tables (including databases that do not contain tables yet), run:

```sql
SELECT s.schema_name, t.table_name
FROM information_schema.schemata AS s
LEFT JOIN information_schema.tables AS t
    ON t.table_schema = s.schema_name
    AND t.table_type = 'BASE TABLE'
WHERE s.schema_name IN (
    'stg_flightdelays',
    'slv_flightdelays',
    'gld_flightdelays'
)
ORDER BY s.schema_name, t.table_name;
```

All three notebooks connect to MySQL using these environment variables and prompt securely for `MYSQL_PASSWORD` if it is not set:

| Variable | Default | Purpose |
| --- | --- | --- |
| `MYSQL_HOST` | `localhost` | MySQL server hostname |
| `MYSQL_PORT` | `3306` | MySQL server port |
| `MYSQL_DATABASE` | `stg_flightdelays` | Target database name |
| `MYSQL_USER` | `root` | MySQL user |
| `MYSQL_PASSWORD` | None | MySQL password; required |

**Windows (Miniconda Prompt):**

```bat
set "MYSQL_PASSWORD=your-password"
```

Start Jupyter from the same Miniconda Prompt so it inherits the environment variable.

## Run the Project

1. From the repository root, start Jupyter Notebook so the notebooks can locate `data/source/`:

   ```bash
   jupyter notebook
   ```

2. Open [`etl_scripts/extract.ipynb`](./etl_scripts/extract.ipynb).

3. Select the `saturday-data-pipeline` kernel if it is not already active.

4. Run all cells from top to bottom.

The extraction notebook downloads the dataset's CSV files individually into the repository's `data/source/` folder. The current download list is `airlines.csv`, `airports.csv`, `daily_airport_stats.csv`, and `flights_sample.csv`; the Parquet file and other non-CSV files are not downloaded. If the files published by the Kaggle dataset change, update the list in the download cell. The folder is ignored by Git because the source data is large and should not be committed; anyone reproducing the project downloads their own copy from Kaggle.

The extraction notebook creates a MySQL engine and verifies access to the `stg_flightdelays` database. Its ingestion cells load each downloaded CSV into a table with the same name as the file, without the `.csv` extension (for example, `airlines.csv` becomes `airlines`). All source fields are read as strings and explicitly stored as MySQL `TEXT`, preserving values such as leading zeros and literal `NA` strings; empty CSV fields remain empty strings. The only added metadata columns are `_source_file` (the source filename, stored as text) and `_ingested_at` (the UTC ingestion time, stored as a timezone-naive MySQL `DATETIME`). Existing Bronze tables are replaced on each run.

To create and run the Silver layer:

1. In DBeaver, open and execute [`sql_scripts/create-silver-tables.sql`](./sql_scripts/create-silver-tables.sql) to create the typed Silver tables. This script creates tables only; it does not load or transform data.
2. After loading or reloading Bronze data, open [`etl_scripts/silver-type-validation.ipynb`](./etl_scripts/silver-type-validation.ipynb) and run its cells from top to bottom.

The Silver notebook reads Bronze data in chunks, validates and converts selected integer, decimal, and date fields, and maps blanks in those fields to `NULL`. Invalid non-empty values stop the run with an error. It preserves all rows, source columns, and ingestion metadata; it does not add or remove columns, deduplicate, or filter rows. Each run replaces all four Silver tables within one transaction, so an error rolls back the replacement.

To build the Gold reporting model:

1. In DBeaver, execute [`sql_scripts/create-gold-tables.sql`](./sql_scripts/create-gold-tables.sql) to create the Gold dimensions and fact tables.
2. After loading or reloading Silver data, open [`etl_scripts/gold-star-schema.ipynb`](./etl_scripts/gold-star-schema.ipynb) and run its cells from top to bottom.

The Gold model contains `dim_date`, `dim_airline`, and `dim_airport`, plus two facts at different grains: `fact_flight_sample` has one row per flight record in the source sample, and `fact_airport_daily` has one row per airport per date. Both facts connect to `dim_date`; the daily fact also connects to `dim_airport`, while the flight fact connects to `dim_airline` and uses `dim_airport` for both origin and destination. Do not relate the fact tables directly; analyze them through their shared dimensions. In Power BI, one of the two airport relationships is typically inactive; use a role-playing copy of the airport dimension if reports need independent origin and destination slicers.

The airline and airport summary totals in Silver are not mixed into the dimensions or these facts because they have different grains. The Gold notebook uses only descriptive airline and airport fields to build those dimensions. The current flight fact is based on `flights_sample.csv`, so its reporting represents that sample rather than all flights in the source dataset.

## Architecture Diagrams

### ETL Flow

![ETL flow from Kaggle through Bronze, Silver, and Gold to reporting](./docs/images/etl-flow.png)

### Gold Star Schema

![Gold star schema with shared dimensions and flight and airport daily facts](./docs/images/gold-star-schema.png)

## Reproducibility Notes

- Use the Python version listed in the **Prerequisites** section.
- Run the cells in each notebook in their displayed order: extract first, Silver validation and typing second, then the Gold load.
- A dataset update on Kaggle may change the downloaded files because the notebook requests the latest version. Check the Kaggle dataset page for version-specific information if you need an exact snapshot.
- Keep secrets, authentication tokens, and downloaded data out of Git.
