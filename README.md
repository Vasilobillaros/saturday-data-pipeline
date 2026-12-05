# Saturday Data Pipeline

A learning project for building a data pipeline with a medallion architecture. The repository downloads US flight delays and cancellations data from Kaggle, loads it into Bronze, and transforms selected fields into typed Silver tables using Python. Gold modeling is planned.

**Author:** Vasilis Panagopoulos

## Project Goal

The goal is to practice data engineering concepts end to end, including data ingestion, transformation, data modeling, and visualization.

The pipeline uses three layers:

| Layer | Purpose |
| --- | --- |
| **Bronze** | Act as the raw landing layer: keep source CSV field values as text, without cleansing or business transformations, and add only two metadata columns: `_source_file` and `_ingested_at`. |
| **Silver** | Validate Bronze values and convert selected fields into typed datasets for downstream modeling. |
| **Gold** | Provide analysis-ready tables for reporting and business intelligence. |

The Gold layer will be suitable for tools such as Power BI or Tableau. One notebook implements CSV ingestion into Bronze, and a separate notebook performs the Silver transformations in Python. Gold modeling remains future work.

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

The project uses MySQL on `localhost:3306`. Create one database for each medallion layer:

```sql
CREATE DATABASE stg_flightdelays;
CREATE DATABASE slv_flightdelays;
CREATE DATABASE gld_flightdelays;
```

MySQL treats a schema as a database. `stg_flightdelays` is the Bronze database, and `slv_flightdelays` stores its typed Silver tables. `gld_flightdelays` is reserved for future Gold work. Bronze tables use the CSV filename without its extension (for example, `airlines` for `airlines.csv`).

You can verify that all three databases exist and see their tables in DBeaver with:

```sql
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name LIKE '%flightdelays'
ORDER BY schema_name;
```

The notebook connects to the database using these environment variables, and prompts securely for `MYSQL_PASSWORD` if it is not set:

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

1. Start Jupyter Notebook:

   ```bash
   jupyter notebook
   ```

2. Open [`etl_scripts/FlightDelays.ipynb`](./etl_scripts/FlightDelays.ipynb).

3. Select the `saturday-data-pipeline` kernel if it is not already active.

4. Run all cells from top to bottom.

The notebook will install `kagglehub` and download the dataset's CSV files individually into the repository's `data/source/` folder. The current download list is `airlines.csv`, `airports.csv`, `daily_airport_stats.csv`, and `flights_sample.csv`; the Parquet file and other non-CSV files are not downloaded. If the files published by the Kaggle dataset change, update the list in the download cell. The folder is ignored by Git because the source data is large and should not be committed; anyone reproducing the project downloads their own copy from Kaggle.

The notebook creates a MySQL engine and verifies access to the `stg_flightdelays` database. Its ingestion cells load each downloaded CSV into a table with the same name as the file, without the `.csv` extension (for example, `airlines.csv` becomes `airlines`). All source fields are read as strings and explicitly stored as MySQL `TEXT`, preserving values such as leading zeros and literal `NA` strings; empty CSV fields remain empty strings. The only added metadata columns are `_source_file` (the source filename, stored as text) and `_ingested_at` (the UTC ingestion time, stored as a timezone-naive MySQL `DATETIME`). Existing Bronze tables are replaced on each run.

To create and run the Silver layer:

1. In DBeaver, open and execute [`sql_scripts/create-silver-tables.sql`](./sql_scripts/create-silver-tables.sql) to create the typed Silver tables.
2. After loading or reloading Bronze data, open [`etl_scripts/SilverTransformations.ipynb`](./etl_scripts/SilverTransformations.ipynb) and run its cells from top to bottom.

The notebook reads Bronze data in chunks, validates and converts selected numeric and date fields, maps blanks in those fields to `NULL`, and appends the transformed rows to the pre-created Silver tables. It preserves all rows, text fields, and ingestion metadata without deduplication or filtering. The four Silver tables are replaced within one transaction each time the notebook is run; an error rolls back the replacement.

## Reproducibility Notes

- Use the Python version listed in the **Prerequisites** section.
- Run the notebook cells in their displayed order.
- A dataset update on Kaggle may change the downloaded files because the notebook requests the latest version. Check the Kaggle dataset page for version-specific information if you need an exact snapshot.
- Keep secrets, authentication tokens, and downloaded data out of Git.
