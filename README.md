# Satellite Methane Investigation Pipeline

A data pipeline for collecting and analyzing published satellite methane observations. The project groups observations by location to identify areas with repeated detections.

## Features

- Collects data from the Carbon Mapper API.
- Archives raw JSON and stores cleaned records in Parquet and DuckDB.
- Supports incremental updates, revision history and offline replay.
- Uses SQL and H3 for location-based analysis.
- Generates maps and reports for 30-day, 90-day and historical observations.

## Results

The historical dataset contains 21,329 observations. Of the geographic grid cells analyzed, 2,814 had eligible observations on multiple dates. These locations are candidates for further investigation.

![Historical investigation report](docs/images/investigation-report.png)

## Tech stack

Python, SQL, DuckDB, Parquet, H3, Plotly, Folium, Docker and pytest.

## Run locally

Start Docker Desktop and run in PowerShell:

```powershell
docker compose run --build --rm pipeline
Start-Process .\reports\report.html
```

To collect current published data:

```powershell
docker compose run --rm pipeline --root /data/live --output /reports/live run
Start-Process .\reports\live\report.html
```

## Data

Data provided by Carbon Mapper, Inc. The included historical snapshot contains 21,329 observations from a selected satellite scope. Data and derivatives remain subject to the provider's non-commercial, attribution and redistribution conditions. See [data notice](DATA_NOTICE.md) and [terms of use](https://carbonmapper.org/terms).

Repeated detections are investigation leads, not proof of continuous leaks or specific emitting facilities. See [findings](docs/FINDINGS.md).
