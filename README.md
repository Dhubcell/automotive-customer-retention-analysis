# Automotive Customer Retention & Churn Analysis

## Project Overview
This project analyzes customer retention, churn behavior, and repeat-visit patterns across a multi-brand car service center dataset (2,500 service records) using PostgreSQL. The goal is to identify drop-off points in customer service cycles and provide actionable insights to improve repeat visits.

## Key Analysis & Methodology
* **Cohort Retention Matrix (M0–M6):** Tracked customer return rates over subsequent months from their first service visit.
* **Churn & Repeat Visit Analysis:** Evaluated customer churn using a 180-day inactivity threshold and calculated inter-visit intervals using window functions (`LAG()`).
* **Brand-Level Breakdown:** Compared retention and service frequency across vehicle brands using `ROLLUP`.
* **Statistical Significance Testing:** Applied a two-proportion Z-test with 95% confidence intervals to validate retention differences across customer segments.

## Repository Structure
* `Automotive_Customer_Retention_Analysis.sql` – Complete PostgreSQL script containing schema setup, cohort queries, churn calculations, and statistical tests.
* `Automotive_Customer_Retention_ER_Diagram.png` – Entity-Relationship diagram illustrating the database schema (`service_visits`).
* `Automotive_Customer_Retention_Query_Results_Report.pdf` – Summary report with query outputs and business recommendations.

## Tools Used
* **Database & Querying:** PostgreSQL (CTEs, Window Functions, Statistical Aggregations)
* **Data Modeling & Reporting:** ER Diagramming, PDF Reporting
