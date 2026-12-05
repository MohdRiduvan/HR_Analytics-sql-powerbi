-- ============================================================
-- HR Analytics | data_cleaning.sql
-- ============================================================
USE hr;
SET SQL_SAFE_UPDATES = 0;

-- 1. Profiling 
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT EmpID) AS unique_emp FROM employee;
SELECT DISTINCT Sex FROM employee;
SELECT DISTINCT Department FROM employee;
SELECT DateofHire, DateofTermination, DOB FROM employee LIMIT 5;

-- 2. Build clean table
DROP TABLE IF EXISTS employee_clean;

CREATE TABLE employee_clean AS
SELECT
    TRIM(Employee_Name)                         AS Employee_Name,
    EmpID,
    DeptID,
    PositionID,
    ManagerID,
    Salary,
    Termd,
    TRIM(Position)                              AS Position,
    TRIM(State)                                 AS State,
    Zip,
    TRIM(Sex)                                   AS Sex,
    TRIM(MaritalDesc)                           AS MaritalDesc,
    TRIM(CitizenDesc)                           AS CitizenDesc,
    TRIM(HispanicLatino)                        AS HispanicLatino,
    TRIM(RaceDesc)                              AS RaceDesc,
    STR_TO_DATE(DOB, '%m/%d/%y')                AS DOB,
    STR_TO_DATE(DateofHire, '%m/%d/%Y')         AS DateofHire,
    STR_TO_DATE(NULLIF(TRIM(DateofTermination),''), '%m/%d/%Y') AS DateofTermination,
    NULLIF(TRIM(TermReason),'')                 AS TermReason,
    TRIM(EmploymentStatus)                      AS EmploymentStatus,
    TRIM(Department)                            AS Department,
    TRIM(ManagerName)                           AS ManagerName,
    TRIM(RecruitmentSource)                     AS RecruitmentSource,
    TRIM(PerformanceScore)                      AS PerformanceScore,
    EngagementSurvey,
    EmpSatisfaction,
    SpecialProjectsCount,
    STR_TO_DATE(LastPerformanceReview_Date, '%m/%d/%Y') AS LastPerformanceReview_Date,
    DaysLateLast30,
    Absences
FROM employee;

-- 3. Fix DOB century (2-digit years read as 20xx -> 19xx)
UPDATE employee_clean
SET DOB = DATE_SUB(DOB, INTERVAL 100 YEAR)
WHERE DOB > CURDATE();

-- 4. Add derived columns FIRST
ALTER TABLE employee_clean
  ADD COLUMN Age INT,
  ADD COLUMN Tenure_Years DECIMAL(5,2),
  ADD COLUMN Age_Group VARCHAR(10),
  ADD COLUMN Tenure_Band VARCHAR(15),
  ADD COLUMN Salary_Band VARCHAR(15);

-- 5. Fill them using the dataset's reference date (not CURDATE)
UPDATE employee_clean
SET Age = TIMESTAMPDIFF(YEAR, DOB, '2019-09-30'),
    Tenure_Years = ROUND(
        DATEDIFF(COALESCE(DateofTermination, '2019-09-30'), DateofHire) / 365.25, 2);

UPDATE employee_clean
SET Age_Group = CASE
        WHEN Age < 30 THEN '<30'
        WHEN Age < 40 THEN '30-39'
        WHEN Age < 50 THEN '40-49'
        WHEN Age < 60 THEN '50-59'
        ELSE '60+' END,
    Tenure_Band = CASE
        WHEN Tenure_Years < 2 THEN '0-2 yrs'
        WHEN Tenure_Years < 5 THEN '2-5 yrs'
        WHEN Tenure_Years < 10 THEN '5-10 yrs'
        ELSE '10+ yrs' END,
    Salary_Band = CASE
        WHEN Salary < 55000 THEN 'Low'
        WHEN Salary < 70000 THEN 'Medium'
        WHEN Salary < 90000 THEN 'High'
        ELSE 'Very High' END;

-- 6. Data quality checks
-- SELECT COUNT(*) - COUNT(DISTINCT EmpID) AS duplicate_empids FROM employee_clean;

SELECT
    SUM(DOB IS NULL)               AS null_dob,
    SUM(DateofHire IS NULL)        AS null_hire,
    SUM(Salary IS NULL)            AS null_salary,
    SUM(DateofTermination IS NULL) AS active_employees
FROM employee_clean;

SELECT Termd, COUNT(*) AS n, SUM(DateofTermination IS NULL) AS no_term_date
FROM employee_clean
GROUP BY Termd;

SELECT Tenure_Band, COUNT(*) AS n FROM employee_clean GROUP BY Tenure_Band;

-- 7. Primary key + final check
ALTER TABLE employee_clean ADD PRIMARY KEY (EmpID);
SELECT * FROM employee_clean LIMIT 10;
SELECT COUNT(*) AS rows_in_clean FROM employee_clean;

-- ============================================================
-- HR Analytics | exploratory_and_kpi
-- ============================================================

-- ---------- A. HEADCOUNT ----------
-- A1. Overall snapshot
SELECT
    COUNT(*)                                   AS Total_Employees,
    SUM(Termd = 0)                             AS Active_Employees,
    SUM(Termd = 1)                             AS Terminated_Employees,
    ROUND(AVG(Salary), 0)                      AS Avg_Salary,
    ROUND(AVG(Tenure_Years), 2)                AS Avg_Tenure_Yrs
FROM employee_clean;

-- A2. Active headcount by department
SELECT Department, COUNT(*) AS Active_Headcount
FROM employee_clean
WHERE Termd = 0
GROUP BY Department
ORDER BY active_headcount DESC;

-- A3. Gender, race, age group, state
-- SELECT Sex, COUNT(*) AS headcount FROM employee_clean WHERE Termd = 0 GROUP BY Sex;
-- SELECT RaceDesc, COUNT(*) AS headcount FROM employee_clean WHERE Termd = 0 GROUP BY RaceDesc ORDER BY headcount DESC;
-- SELECT Age_Group, COUNT(*) AS headcount FROM employee_clean WHERE Termd = 0 GROUP BY Age_Group ORDER BY Age_Group;
-- SELECT State, COUNT(*) AS headcount FROM employee_clean WHERE Termd = 0 GROUP BY State ORDER BY headcount DESC;

-- ---------- B. ATTRITION ----------
-- B1. Overall attrition rate
SELECT ROUND(100 * SUM(Termd) / COUNT(*), 2) AS attrition_rate_pct
FROM employee_clean;

-- B2. Attrition by department
SELECT Department,
       COUNT(*)                                AS total,
       SUM(Termd)                              AS left_company,
       ROUND(100 * SUM(Termd) / COUNT(*), 2)   AS attrition_pct
FROM employee_clean
GROUP BY Department
ORDER BY attrition_pct DESC;

-- B3. Attrition by manager (min 5 employees)
SELECT ManagerName,
       COUNT(*)                                AS team_size,
       SUM(Termd)                              AS left_company,
       ROUND(100 * SUM(Termd) / COUNT(*), 2)   AS attrition_pct
FROM employee_clean
GROUP BY ManagerName
HAVING COUNT(*) >= 5
ORDER BY attrition_pct DESC;

-- B4. Attrition by recruitment source
SELECT RecruitmentSource,
       COUNT(*)                                AS total,
       ROUND(100 * SUM(Termd) / COUNT(*), 2)   AS attrition_pct,
       ROUND(AVG(Tenure_Years), 2)             AS avg_tenure_yrs
FROM employee_clean
GROUP BY RecruitmentSource
ORDER BY attrition_pct DESC;

-- B5. Attrition by tenure band, age group, salary band
SELECT Tenure_Band, COUNT(*) AS total, SUM(Termd) AS left_company,
       ROUND(100 * SUM(Termd) / COUNT(*), 2) AS attrition_pct
FROM employee_clean GROUP BY Tenure_Band ORDER BY attrition_pct DESC;

SELECT Age_Group, COUNT(*) AS total, SUM(Termd) AS left_company,
       ROUND(100 * SUM(Termd) / COUNT(*), 2) AS attrition_pct
FROM employee_clean GROUP BY Age_Group ORDER BY attrition_pct DESC;

SELECT Salary_Band, COUNT(*) AS total, SUM(Termd) AS left_company,
       ROUND(100 * SUM(Termd) / COUNT(*), 2) AS attrition_pct
FROM employee_clean GROUP BY Salary_Band ORDER BY attrition_pct DESC;

-- B6. Top termination reasons
SELECT TermReason, COUNT(*) AS n,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_exits
FROM employee_clean
WHERE Termd = 1
GROUP BY TermReason
ORDER BY n DESC;

-- B7. Voluntary vs involuntary
SELECT EmploymentStatus, COUNT(*) AS n
FROM employee_clean
WHERE Termd = 1
GROUP BY EmploymentStatus;

-- ---------- C. SALARY & PAY EQUITY ----------
-- C1. Salary by department
SELECT Department,
       ROUND(AVG(Salary),0) AS avg_salary,
       MIN(Salary) AS min_salary,
       MAX(Salary) AS max_salary
FROM employee_clean
GROUP BY Department
ORDER BY avg_salary DESC;

-- C2. Gender pay gap overall and within department
SELECT Sex, ROUND(AVG(Salary),0) AS avg_salary, COUNT(*) AS n
FROM employee_clean GROUP BY Sex;

SELECT Department, Sex, ROUND(AVG(Salary),0) AS avg_salary, COUNT(*) AS n
FROM employee_clean
GROUP BY Department, Sex
ORDER BY Department, Sex;

-- C3. Average salary by race
SELECT RaceDesc, ROUND(AVG(Salary),0) AS avg_salary, COUNT(*) AS n
FROM employee_clean GROUP BY RaceDesc ORDER BY avg_salary DESC;

-- ---------- D. PERFORMANCE & ENGAGEMENT ----------
-- D1. Active vs terminated comparison
SELECT Termd,
       ROUND(AVG(EngagementSurvey),2)   AS avg_engagement,
       ROUND(AVG(EmpSatisfaction),2)    AS avg_satisfaction,
       ROUND(AVG(Absences),1)           AS avg_absences,
       ROUND(AVG(DaysLateLast30),2)     AS avg_days_late,
       ROUND(AVG(SpecialProjectsCount),2) AS avg_special_projects,
       ROUND(AVG(Salary),0)             AS avg_salary
FROM employee_clean
GROUP BY Termd;

-- D2. Performance score distribution
SELECT PerformanceScore, COUNT(*) AS n,
       ROUND(100 * SUM(Termd) / COUNT(*), 2) AS attrition_pct
FROM employee_clean
GROUP BY PerformanceScore
ORDER BY n DESC;

-- D3. Department engagement, satisfaction, absences
SELECT Department,
       ROUND(AVG(EngagementSurvey),2) AS avg_engagement,
       ROUND(AVG(EmpSatisfaction),2)  AS avg_satisfaction,
       ROUND(AVG(Absences),1)         AS avg_absences
FROM employee_clean
GROUP BY Department
ORDER BY avg_engagement DESC;

-- D4. Recruitment source quality (performance + engagement)
SELECT RecruitmentSource,
       COUNT(*) AS hires,
       ROUND(AVG(EngagementSurvey),2) AS avg_engagement,
       ROUND(AVG(Salary),0) AS avg_salary
FROM employee_clean
GROUP BY RecruitmentSource
ORDER BY hires DESC;


-- ---------- 1. RANK: top 3 paid employees per department ----------
SELECT *
FROM (
    SELECT Department, Employee_Name, Position, Salary,
           DENSE_RANK() OVER (PARTITION BY Department ORDER BY Salary DESC) AS salary_rank
    FROM employee_clean
    WHERE Termd = 0
) ranked
WHERE salary_rank <= 3
ORDER BY Department, salary_rank;

-- ---------- 2. Subquery: employees paid above their department average ----------
SELECT e.Employee_Name, e.Department, e.Salary,
       ROUND(d.avg_sal, 0) AS dept_avg,
       ROUND(100 * (e.Salary - d.avg_sal) / d.avg_sal, 1) AS pct_above_avg
FROM employee_clean e
JOIN (
    SELECT Department, AVG(Salary) AS avg_sal
    FROM employee_clean
    GROUP BY Department
) d ON d.Department = e.Department
WHERE e.Salary > d.avg_sal AND e.Termd = 0
ORDER BY pct_above_avg DESC
LIMIT 15;

-- ---------- 3. Underpaid but high performers (flight risk) ----------
SELECT Employee_Name, Department, PerformanceScore, Salary, EngagementSurvey
FROM employee_clean
WHERE Termd = 0
  AND PerformanceScore IN ('Exceeds', 'Fully Meets')
  AND Salary < (SELECT AVG(Salary) FROM employee_clean AS x
                WHERE x.Department = employee_clean.Department)
  AND EmpSatisfaction <= 3
ORDER BY EngagementSurvey ASC
limit 15;

-- ---------- 4. Salary percentile within position (NTILE) ----------
SELECT Position, Employee_Name, Salary,
       NTILE(4) OVER (PARTITION BY Position ORDER BY Salary) AS salary_quartile
FROM employee_clean
WHERE Termd = 0;


