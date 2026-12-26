-- Silver record count
SELECT COUNT(*) AS SILVER_COUNT
FROM dbo.doctors_cleaned;

-- Gold record count
SELECT COUNT(*) AS GOLD_COUNT
FROM dbo.doctors_summary;

-- Business reconciliation
SELECT SUM(TOTAL_DOCTORS) AS TOTAL_DOCTORS
FROM dbo.doctors_summary;

-- Duplicate validation
SELECT DOCTOR_ID, COUNT(*) AS TOTAL
FROM dbo.doctors_cleaned
GROUP BY DOCTOR_ID
HAVING COUNT(*) > 1;
