-- Use UTC for consistent observation timestamps.
SET TimeZone='UTC';

-- Inspect recent pipeline runs and errors.
SELECT run_id, mode, status, started_at, finished_at, metrics_json, error
FROM pipeline_runs ORDER BY started_at DESC LIMIT 10;

-- Quality checks from the most recent run with recorded checks.
SELECT q.* FROM quality_results q
JOIN pipeline_runs p USING (run_id)
WHERE q.run_id = (SELECT q2.run_id FROM quality_results q2
                 JOIN pipeline_runs p2 USING (run_id) ORDER BY p2.started_at DESC LIMIT 1)
ORDER BY severity, check_name;

-- Multiple dates in one cell are a reason to investigate, not proof of continuous leakage.
SELECT q.review_order, q.h3_cell, d.center_latitude, d.center_longitude,
       q.observations, q.eligible_observation_days,
       q.peak_observed_rate_kg_hr, q.unrated_observations
FROM mart_review_queue q JOIN dim_location d USING (h3_cell)
ORDER BY review_order LIMIT 25;

-- List eligible rates with their reported uncertainty.
SELECT plume_id, observed_at, platform, sector_code,
       emission_rate_kg_hr, uncertainty_kg_hr, plume_quality, raw_page
FROM fact_observations WHERE review_eligible
ORDER BY emission_rate_kg_hr DESC, plume_id LIMIT 20;

-- Coverage and publication patterns can affect these counts.
SELECT * FROM mart_monthly ORDER BY observation_month, instrument;

-- Count observations, missing rates and eligible records by quality rating.
SELECT plume_quality, count(*) AS observations,
       count(*) FILTER (WHERE emission_rate_kg_hr IS NULL) AS missing_rates,
       count(*) FILTER (WHERE review_eligible) AS screening_eligible
FROM fact_observations GROUP BY plume_quality ORDER BY observations DESC;

-- Compare current observations, versions and retirements.
SELECT (SELECT count(*) FROM fact_observations) AS current_observations,
       (SELECT count(*) FROM observation_versions) AS encountered_versions,
       (SELECT count(*) FROM retirements) AS recorded_retirements;

-- Recent activity by cell, relative to the last committed source cutoff (UTC).
-- Count observations separately from distinct dates with a positive eligible rate.
WITH dated AS (
    SELECT f.*, c.applied_cutoff AS cutoff,
           CAST(f.observed_at AS DATE) AS observation_date,
           CAST(c.applied_cutoff AS DATE) AS cutoff_date,
           f.review_eligible AND f.emission_rate_kg_hr > 0 AS eligible
    FROM fact_observations f CROSS JOIN checkpoint c
    WHERE f.observed_at <= c.applied_cutoff
)
SELECT h3_cell,
       max(observed_at) AS latest_observation,
       date_diff('day', max(observation_date), max(cutoff_date)) AS days_since_last_observation,
       count(*) FILTER (WHERE observation_date >= cutoff_date - 29) AS observations_30d,
       count(*) FILTER (WHERE observation_date >= cutoff_date - 89) AS observations_90d,
       count(DISTINCT observation_date) FILTER (WHERE eligible AND observation_date >= cutoff_date - 29) AS eligible_dates_30d,
       count(DISTINCT observation_date) FILTER (WHERE eligible AND observation_date >= cutoff_date - 89) AS eligible_dates_90d,
       count(DISTINCT observation_date) FILTER (WHERE eligible) AS eligible_dates_all_time
FROM dated GROUP BY h3_cell
ORDER BY eligible_dates_30d DESC, eligible_dates_90d DESC, latest_observation DESC, h3_cell;
