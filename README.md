# HR Analytics: Attrition, Pay Equity and Retention (MySQL + Power BI)

An end-to-end HR analytics project. I cleaned and analyzed employee data in **MySQL**, then built an interactive **Power BI** dashboard to show who leaves, why, and whether pay is fair.

![Dashboard](screenshot/dashboard.png)

---

## Business problem
HR leadership wants to understand:
- Which departments and tenure groups lose the most employees?
- Why do employees leave?
- Is pay fair across gender and departments?
- Which good performers are at risk of leaving?

## Dataset
- **Source:** [Human Resources Data Set (Kaggle)](https://www.kaggle.com/datasets/rhuebner/human-resources-data-set/data)
- **Size:** about 311 employees, 36 columns
- **Covers:** demographics, salary, department, manager, recruitment source, performance, engagement, satisfaction, absences and termination details

## Tools
| Tool | Use |
|---|---|
| MySQL 8 + Workbench | Data cleaning, analysis, views |
| Power BI Desktop | Dashboard and DAX measures |
| GitHub | Version control and portfolio |

## Project structure
```
hr-analytics-sql-powerbi/
├── data/          raw CSV + cleaned CSV
├── sql/           cleaning and analysis scripts
├── dashboard/     Power BI file (.pbix)
├── screenshot/        query and dashboard screenshots
└── README.md
```

## Data cleaning (MySQL)
- Fixed the BOM character in the first column name
- Trimmed text columns (`Department`, `Sex`, `Position` and others)
- Converted text dates to proper `DATE` columns, and fixed two-digit birth years
- Checked duplicates, NULLs and the `Termd` flag against termination dates
- Created derived columns: `Age`, `Tenure_Years`, `Age_Group`, `Tenure_Band`, `Salary_Band`
- Used the dataset's reference date (2019-09-30) instead of today, so tenure is not inflated

## SQL concepts used
- `GROUP BY`, `HAVING`, `CASE WHEN`
- Subqueries and correlated subqueries
- Window functions: `DENSE_RANK()`, `NTILE()`, `SUM() OVER()`
- Joins and derived tables
- Views for the dashboard layer

## Key queries

### Top 3 paid employees per department (`DENSE_RANK`)
```sql
SELECT *
FROM (
    SELECT Department, Employee_Name, Position, Salary,
           DENSE_RANK() OVER (PARTITION BY Department ORDER BY Salary DESC) AS salary_rank
    FROM employee_clean
    WHERE Termd = 0
) ranked
WHERE salary_rank <= 3;
```

## Dashboard
Built in Power BI with KPI cards (Total Employees, Active Employees, Avg Salary, Attrition %), male and female counts, and these visuals:
- Attrition % by department
- Attrition % by tenure band
- Average salary by department and gender
- Top termination reasons
- Engagement by department
- Flight-risk employee table
- Slicers for Age Group and Tenure Band

## Key insights
> Replace the values in brackets with your own results.

1. **Attrition is 34% overall.** Production has the highest rate at 41%.
2. **Employees in the 0-2 yrs band leave most often**, so early-tenure retention needs attention.
3. **The top termination reasons are Another position and Unhappy.**

## Recommendations
1. Run stay interviews in Sales and for employees in their first 2 years.
2. Review pay for the flight-risk group before they resign.
3. Address the top exit reasons, such as another position, with targeted policies.
4. Audit pay by gender within each department.

## How to run
1. Download the dataset from Kaggle and import it into MySQL as `hr.employee`.
2. Run `sql/01_data_cleaning_fixed.sql`.
3. Run the analysis queries in `sql/` (and create the views).
4. Export `employee_clean` to CSV, or connect Power BI to MySQL.
5. Open `dashboard/hr_dashboard.pbix` and click **Refresh**.

## Contact
**MOHAMED RIDUVAN AZBER**
Email: **[riduvanazber09@gmail.com]**
