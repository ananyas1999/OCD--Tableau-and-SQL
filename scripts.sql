-- OCD analysis queries (MySQL)
-- Source table: dataset (loaded from dataset.csv) in project_db1.
-- YBOCS_Total is the sum of the Y-BOCS obsession and compulsion scores.
-- Queries are grouped by the five problems documented in README.md.

USE project_db1;

-- Preview and inspect the source data
SELECT * FROM dataset LIMIT 10;
DESCRIBE dataset;

SELECT                            #handle nulls
  COUNT(*) AS total_rows,
  SUM(CASE WHEN `Education Level` IS NULL THEN 1 ELSE 0 END) AS missing_education,
  SUM(CASE WHEN `Marital Status` IS NULL THEN 1 ELSE 0 END) AS missing_marital_status,
  SUM(CASE WHEN `Family History of OCD` IS NULL THEN 1 ELSE 0 END) AS missing_family_history
FROM dataset;

-- Problem 1: OCD severity analysis
-- Severity view reused by the breakdowns below; OR REPLACE keeps this script rerunnable.
CREATE OR REPLACE VIEW ocd_severity_view AS
SELECT 
    `Patient ID`,
    `Education Level`,
    `Marital Status`,
    `Family History of OCD`,
    `Previous Diagnoses`,
    `Y-BOCS Score (Obsessions)` + `Y-BOCS Score (Compulsions)` AS YBOCS_Total
FROM dataset
WHERE `Y-BOCS Score (Obsessions)` IS NOT NULL 
  AND `Y-BOCS Score (Compulsions)` IS NOT NULL;

SELECT `Education Level`, #YBOCS Avg by Education Level
       ROUND(AVG(YBOCS_Total), 2) AS avg_ybocs
FROM ocd_severity_view
GROUP BY `Education Level`
ORDER BY avg_ybocs DESC;

SELECT `Marital Status`,  #by marital status
       ROUND(AVG(YBOCS_Total), 2) AS avg_ybocs
FROM ocd_severity_view
GROUP BY `Marital Status`
ORDER BY avg_ybocs DESC;

SELECT `Family History of OCD`,   #family_history
       ROUND(AVG(YBOCS_Total), 2) AS avg_ybocs
FROM ocd_severity_view
GROUP BY `Family History of OCD`
ORDER BY avg_ybocs DESC;

SELECT 
  `Patient ID`,
  `Education Level`,
  `Marital Status`,
  `Family History of OCD`,
  `Previous Diagnoses`,
  (`Y-BOCS Score (Obsessions)` + `Y-BOCS Score (Compulsions)`) AS YBOCS_Total
FROM dataset
WHERE `Y-BOCS Score (Obsessions)` IS NOT NULL 
  AND `Y-BOCS Score (Compulsions)` IS NOT NULL;

-- Problem 2: comorbidities by compulsion pattern
SELECT 
  `Compulsion Type`,
  COUNT(*) AS total_patients,
  SUM(CASE WHEN `Depression Diagnosis` = 'Yes' THEN 1 ELSE 0 END) AS with_depression,
  SUM(CASE WHEN `Anxiety Diagnosis` = 'Yes' THEN 1 ELSE 0 END) AS with_anxiety
FROM dataset
GROUP BY `Compulsion Type`;

-- Problem 3: obsession-compulsion pairs (obsession loops)
SELECT 
  `Obsession Type`,
  `Compulsion Type`,
  COUNT(*) AS pair_count
FROM dataset
GROUP BY `Obsession Type`, `Compulsion Type`
ORDER BY pair_count DESC;


-- Problem 4: symptom duration vs. severity
SELECT 
  `Patient ID`,
  `Duration of Symptoms (months)` AS Duration,
  (`Y-BOCS Score (Obsessions)` + `Y-BOCS Score (Compulsions)`) AS YBOCS_Total,
  `Depression Diagnosis`
FROM dataset
WHERE 
  `Duration of Symptoms (months)` IS NOT NULL 
  AND `Y-BOCS Score (Obsessions)` IS NOT NULL 
  AND `Y-BOCS Score (Compulsions)` IS NOT NULL;

-- Problem 5: silent sufferers
-- Low total severity (YBOCS_Total < 30, as defined in README.md) but a
-- comorbid depression or anxiety diagnosis.
SELECT
  `Patient ID`,
  `Obsession Type`,
  `Compulsion Type`,
  (`Y-BOCS Score (Obsessions)` + `Y-BOCS Score (Compulsions)`) AS YBOCS_Total,
  `Depression Diagnosis`,
  `Anxiety Diagnosis`,
  `Medications`
FROM dataset
WHERE `Y-BOCS Score (Obsessions)` IS NOT NULL
  AND `Y-BOCS Score (Compulsions)` IS NOT NULL
  AND (`Y-BOCS Score (Obsessions)` + `Y-BOCS Score (Compulsions)`) < 30
  AND (`Depression Diagnosis` = 'Yes' OR `Anxiety Diagnosis` = 'Yes')
ORDER BY YBOCS_Total;
