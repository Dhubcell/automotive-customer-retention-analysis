-- STEP 1:  Create the main table for automotive service records.

CREATE TABLE public.service_visits (
    visit_id INT PRIMARY KEY,
    customer_id INT,
    customer_name VARCHAR(150),
    customer_email VARCHAR(150),
    phone VARCHAR(20),
    email VARCHAR(150),
    customer_city VARCHAR(100),
    registration_date DATE,
    brand_id INT,
    brand_name VARCHAR(100),
    centre_id INT,
    centre_name VARCHAR(150),
    centre_city VARCHAR(100),
    service_date DATE,
    service_type VARCHAR(100),
    invoice_amount NUMERIC(12,2),
    visit_status VARCHAR(50)
);

-- Verify that the table has been created.

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
AND table_name = 'service_visits';

-- STEP 2: VERIFY IMPORTED CSV DATA
-- Count the total number of records
-- imported into the service_visits table.

SELECT
    COUNT(*) AS total_records
FROM public.service_visits;

-- STEP 3.1: CHECK TOTAL AND UNIQUE RECORDS
-- Purpose: Identify total records and unique visits.

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT visit_id) AS unique_visits,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM public.service_visits;

-- STEP 3.2: CHECK DUPLICATE VISIT RECORDS
-- Purpose: Identify duplicate visit IDs.

SELECT
    visit_id,
    COUNT(*) AS duplicate_count
FROM public.service_visits
GROUP BY visit_id
HAVING COUNT(*) > 1;

-- STEP 3.3: CHECK MISSING (NULL) VALUES
-- Purpose: Identify missing values in all columns.

SELECT
    COUNT(*) FILTER (WHERE visit_id IS NULL) AS missing_visit_id,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS missing_customer_id,
    COUNT(*) FILTER (WHERE customer_name IS NULL) AS missing_customer_name,
    COUNT(*) FILTER (WHERE customer_email IS NULL) AS missing_customer_email,
    COUNT(*) FILTER (WHERE phone IS NULL) AS missing_phone,
    COUNT(*) FILTER (WHERE email IS NULL) AS missing_email,
    COUNT(*) FILTER (WHERE customer_city IS NULL) AS missing_customer_city,
    COUNT(*) FILTER (WHERE registration_date IS NULL) AS missing_registration_date,
    COUNT(*) FILTER (WHERE brand_id IS NULL) AS missing_brand_id,
    COUNT(*) FILTER (WHERE brand_name IS NULL) AS missing_brand_name,
    COUNT(*) FILTER (WHERE centre_id IS NULL) AS missing_centre_id,
    COUNT(*) FILTER (WHERE centre_name IS NULL) AS missing_centre_name,
    COUNT(*) FILTER (WHERE centre_city IS NULL) AS missing_centre_city,
    COUNT(*) FILTER (WHERE service_date IS NULL) AS missing_service_date,
    COUNT(*) FILTER (WHERE service_type IS NULL) AS missing_service_type,
    COUNT(*) FILTER (WHERE invoice_amount IS NULL) AS missing_invoice_amount,
    COUNT(*) FILTER (WHERE visit_status IS NULL) AS missing_visit_status
FROM public.service_visits;

-- STEP 3.4: CHECK SERVICE STATUS DISTRIBUTION
-- Purpose: Analyze the distribution of service statuses.

SELECT
    visit_status,
    COUNT(*) AS total_visits,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM public.service_visits
GROUP BY visit_status
ORDER BY total_visits DESC;

-- STEP 3.5: CHECK DUPLICATE EMAIL COLUMNS
-- Purpose: Compare customer_email and email values.

SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE customer_email = email
    ) AS matching_emails,
    COUNT(*) FILTER (
        WHERE customer_email <> email
    ) AS different_emails,
    COUNT(*) FILTER (
        WHERE customer_email IS NULL OR email IS NULL
    ) AS missing_emails
FROM public.service_visits;

-- STEP 3.6: REMOVE DUPLICATE EMAIL COLUMN
-- Purpose: Remove the redundant email column.

ALTER TABLE public.service_visits
DROP COLUMN email;

-- STEP 3.7: CHECK SERVICE DATE RANGE
-- Purpose: Identify the date range of service records.

SELECT
    MIN(service_date) AS first_service_date,
    MAX(service_date) AS last_service_date,
    COUNT(DISTINCT DATE_TRUNC('month', service_date))
        AS total_service_months,
    MIN(registration_date) AS first_registration_date,
    MAX(registration_date) AS last_registration_date
FROM public.service_visits;

-- STEP 3.8: CHECK INVALID SERVICE DATES
-- Purpose: Identify services before registration.

SELECT
    visit_id,
    customer_id,
    registration_date,
    service_date
FROM public.service_visits
WHERE service_date < registration_date;

-- STEP 3.8.1: COUNT INVALID SERVICE DATE RECORDS
-- Purpose: Calculate invalid date records and percentage.

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE service_date < registration_date
    ) AS invalid_date_records,

    ROUND(
        COUNT(*) FILTER (
            WHERE service_date < registration_date
        ) * 100.0 / COUNT(*),
        2
    ) AS invalid_percentage

FROM public.service_visits;

-- STEP 3.8.2: CHECK INVALID DATES BY STATUS
-- Purpose: Identify invalid dates for each service status.

SELECT
    visit_status,

    COUNT(*) AS total_visits,

    COUNT(*) FILTER (
        WHERE service_date < registration_date
    ) AS invalid_date_records,

    ROUND(
        COUNT(*) FILTER (
            WHERE service_date < registration_date
        ) * 100.0 / COUNT(*),
        2
    ) AS invalid_percentage

FROM public.service_visits

GROUP BY visit_status

ORDER BY total_visits DESC;

-- STEP 3.8.3: CHECK VALID COMPLETED RECORDS
-- Purpose: Count valid completed service records.

SELECT
    COUNT(*) AS total_completed_records,

    COUNT(*) FILTER (
        WHERE service_date >= registration_date
    ) AS valid_completed_records,

    COUNT(*) FILTER (
        WHERE service_date < registration_date
    ) AS invalid_completed_records

FROM public.service_visits

WHERE visit_status = 'Completed';

-- STEP 3.9: CHECK INVALID INVOICE AMOUNTS
-- Purpose: Identify zero and negative invoice amounts.

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE invoice_amount = 0
    ) AS zero_invoice_amounts,

    COUNT(*) FILTER (
        WHERE invoice_amount < 0
    ) AS negative_invoice_amounts,

    MIN(invoice_amount) AS minimum_invoice_amount,

    MAX(invoice_amount) AS maximum_invoice_amount,

    ROUND(AVG(invoice_amount), 2) AS average_invoice_amount

FROM public.service_visits;

-- STEP 3.10: CHECK SERVICE VISITS BY BRAND
-- Purpose: Analyze service visits across brands.

SELECT
    brand_name,
    COUNT(*) AS total_visits,
    COUNT(DISTINCT customer_id) AS unique_customers,
    ROUND(AVG(invoice_amount), 2) AS average_invoice

FROM public.service_visits

GROUP BY brand_name

ORDER BY total_visits DESC;

-- STEP 3.11: CHECK SERVICE VISITS BY SERVICE TYPE
-- Purpose: Analyze service visits by service type.

SELECT
    service_type,
    COUNT(*) AS total_visits,
    COUNT(DISTINCT customer_id) AS unique_customers,
    ROUND(AVG(invoice_amount), 2) AS average_invoice_amount

FROM public.service_visits

GROUP BY service_type

ORDER BY total_visits DESC;

-- STEP 4.1: CUSTOMER VISIT FREQUENCY ANALYSIS
-- Purpose: Analyze customer visit frequency.

-- Create a CTE to calculate completed visits
-- for each customer.

WITH customer_visits AS (

    SELECT
        customer_id,
        COUNT(*) AS total_visits

    FROM public.service_visits

    WHERE visit_status = 'Completed'

    GROUP BY customer_id
)

-- Summarize customer visit frequency.

SELECT
    COUNT(*) AS total_customers,

    COUNT(*) FILTER (
        WHERE total_visits = 1
    ) AS one_time_customers,

    COUNT(*) FILTER (
        WHERE total_visits > 1
    ) AS repeat_customers,

    ROUND(
        COUNT(*) FILTER (
            WHERE total_visits > 1
        ) * 100.0 / COUNT(*),
        2
    ) AS repeat_customer_percentage

FROM customer_visits;

-- STEP 4.2: CUSTOMER REPEAT FREQUENCY DISTRIBUTION
-- Purpose: Analyze how frequently customers return.

-- Calculate completed service visits for each customer.

WITH customer_visits AS (

    SELECT
        customer_id,
        COUNT(*) AS total_visits

    FROM public.service_visits

    WHERE visit_status = 'Completed'

    GROUP BY customer_id
)

-- Group customers based on their visit frequency.

SELECT
    CASE
        WHEN total_visits = 1 THEN '1 Visit'
        WHEN total_visits BETWEEN 2 AND 3 THEN '2-3 Visits'
        WHEN total_visits BETWEEN 4 AND 5 THEN '4-5 Visits'
        ELSE '6+ Visits'
    END AS visit_frequency,

    COUNT(*) AS total_customers

FROM customer_visits

GROUP BY
    CASE
        WHEN total_visits = 1 THEN '1 Visit'
        WHEN total_visits BETWEEN 2 AND 3 THEN '2-3 Visits'
        WHEN total_visits BETWEEN 4 AND 5 THEN '4-5 Visits'
        ELSE '6+ Visits'
    END

ORDER BY MIN(total_visits);

-- STEP 4.3: REPEAT PURCHASE RATE BY BRAND
-- Purpose: Calculate repeat customer rate for each brand.

-- Calculate completed visits for each customer and brand.

WITH customer_brand_visits AS (

    SELECT
        brand_name,
        customer_id,
        COUNT(*) AS total_visits

    FROM public.service_visits

    WHERE visit_status = 'Completed'

    GROUP BY
        brand_name,
        customer_id
)

-- Calculate total and repeat customers for each brand.

SELECT
    brand_name,

    COUNT(*) AS total_customers,

    COUNT(*) FILTER (
        WHERE total_visits > 1
    ) AS repeat_customers,

    COUNT(*) FILTER (
        WHERE total_visits = 1
    ) AS one_time_customers,

    ROUND(
        COUNT(*) FILTER (
            WHERE total_visits > 1
        ) * 100.0 / COUNT(*),
        2
    ) AS repeat_purchase_rate

FROM customer_brand_visits

GROUP BY brand_name

ORDER BY repeat_purchase_rate DESC;

-- STEP 4.4: CUSTOMER REPEAT VISIT INTERVAL ANALYSIS
-- Purpose: Calculate the number of days between
--          first and second completed service visits.

-- Assign a visit sequence number to each customer.

WITH ranked_visits AS (

    SELECT
        customer_id,
        customer_name,
        service_date,
        visit_id,

        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY service_date, visit_id
        ) AS visit_number

    FROM public.service_visits

    WHERE visit_status = 'Completed'
),

-- Extract the first and second service dates.

customer_repeat_visits AS (

    SELECT
        customer_id,
        customer_name,

        MAX(service_date) FILTER (
            WHERE visit_number = 1
        ) AS first_service_date,

        MAX(service_date) FILTER (
            WHERE visit_number = 2
        ) AS second_service_date

    FROM ranked_visits

    WHERE visit_number <= 2

    GROUP BY customer_id, customer_name

)

-- Calculate the days between first and second visits.

SELECT
    customer_id,
    customer_name,
    first_service_date,
    second_service_date,

    second_service_date - first_service_date
        AS days_between_visits

FROM customer_repeat_visits

WHERE second_service_date IS NOT NULL

ORDER BY days_between_visits;

-- STEP 4.5: OVERALL REPEAT PURCHASE RATE SUMMARY
-- Purpose: Calculate the overall repeat purchase
--          rate using completed service visits.

WITH customer_visit_count AS (
    -- Count completed service visits for each customer
    SELECT
        customer_id,
        COUNT(*) AS total_visits
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
),

repeat_summary AS (
    -- Classify customers based on completed visits
    SELECT
        COUNT(*) AS total_customers,
        COUNT(*) FILTER (
            WHERE total_visits = 1
        ) AS one_time_customers,
        COUNT(*) FILTER (
            WHERE total_visits > 1
        ) AS repeat_customers
    FROM customer_visit_count
)

-- Calculate the overall repeat purchase rate
SELECT
    total_customers,
    one_time_customers,
    repeat_customers,
    ROUND(
        repeat_customers * 100.0 /
        NULLIF(total_customers, 0),
        2
    ) AS repeat_purchase_rate_percentage
FROM repeat_summary;

-- STEP 4.6: CUSTOMER CHURN ANALYSIS
-- Purpose: Identify active and churned customers
--          using a 180-day inactivity period.

WITH reference_date AS (
    -- Find the latest completed service date
    SELECT
        MAX(service_date) AS latest_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
),

customer_last_visit AS (
    -- Find the last completed service date for each customer
    SELECT
        customer_id,
        MAX(service_date) AS last_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
),

customer_churn_status AS (
    -- Classify customers as Active or Churned
    SELECT
        c.customer_id,
        c.last_service_date,
        r.latest_service_date,
        r.latest_service_date - c.last_service_date AS inactive_days,

        CASE
            WHEN c.last_service_date <
                 r.latest_service_date - INTERVAL '180 days'
            THEN 'Churned'
            ELSE 'Active'
        END AS customer_status

    FROM customer_last_visit c
    CROSS JOIN reference_date r
)

-- Display customer-level churn status
SELECT
    customer_id,
    last_service_date,
    latest_service_date,
    inactive_days,
    customer_status
FROM customer_churn_status
ORDER BY inactive_days DESC;

-- STEP 4.7: OVERALL CUSTOMER CHURN RATE SUMMARY
-- Purpose: Calculate active customers, churned
--          customers and overall churn percentage.

WITH reference_date AS (
    -- Find the latest completed service date
    SELECT
        MAX(service_date) AS latest_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
),

customer_last_visit AS (
    -- Find the last completed service date for each customer
    SELECT
        customer_id,
        MAX(service_date) AS last_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
),

customer_status AS (
    -- Classify each customer as Active or Churned
    SELECT
        c.customer_id,
        CASE
            WHEN c.last_service_date <
                 r.latest_service_date - INTERVAL '180 days'
            THEN 'Churned'
            ELSE 'Active'
        END AS status
    FROM customer_last_visit c
    CROSS JOIN reference_date r
)

-- Calculate overall churn metrics
SELECT
    COUNT(*) AS total_customers,

    COUNT(*) FILTER (
        WHERE status = 'Active'
    ) AS active_customers,

    COUNT(*) FILTER (
        WHERE status = 'Churned'
    ) AS churned_customers,

    ROUND(
        COUNT(*) FILTER (
            WHERE status = 'Churned'
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS churn_rate_percentage

FROM customer_status;

-- STEP 4.8: CHURN ANALYSIS BY CUSTOMER CITY
-- Purpose: Calculate customer churn rate for
--          each customer city.

WITH reference_date AS (
    -- Find the latest completed service date
    SELECT
        MAX(service_date) AS latest_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
),

customer_last_visit AS (
    -- Find the last completed service date for each customer
    SELECT
        customer_id,
        MAX(service_date) AS last_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
),

customer_details AS (
    -- Get one city record for each customer
    SELECT DISTINCT
        customer_id,
        customer_city
    FROM public.service_visits
),

customer_status AS (
    -- Classify customers as Active or Churned
    SELECT
        c.customer_id,
        d.customer_city,
        CASE
            WHEN c.last_service_date <
                 r.latest_service_date - INTERVAL '180 days'
            THEN 'Churned'
            ELSE 'Active'
        END AS status
    FROM customer_last_visit c
    JOIN customer_details d
        ON c.customer_id = d.customer_id
    CROSS JOIN reference_date r
)

-- Calculate city-wise churn metrics
SELECT
    customer_city,
    COUNT(*) AS total_customers,

    COUNT(*) FILTER (
        WHERE status = 'Active'
    ) AS active_customers,

    COUNT(*) FILTER (
        WHERE status = 'Churned'
    ) AS churned_customers,

    ROUND(
        COUNT(*) FILTER (
            WHERE status = 'Churned'
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS churn_rate_percentage

FROM customer_status
GROUP BY customer_city
ORDER BY churn_rate_percentage DESC;

-- STEP 4.9: CUSTOMER INACTIVITY PERIOD ANALYSIS
-- Purpose: Group customers by days since their
--          last completed service visit.

WITH reference_date AS (
    -- Find the latest completed service date
    SELECT
        MAX(service_date) AS latest_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
),

customer_last_visit AS (
    -- Find each customer's last completed service date
    SELECT
        customer_id,
        MAX(service_date) AS last_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
),

customer_inactivity AS (
    -- Calculate days since the last completed service
    SELECT
        c.customer_id,
        r.latest_service_date - c.last_service_date AS inactive_days
    FROM customer_last_visit c
    CROSS JOIN reference_date r
)

-- Group customers by inactivity period
SELECT
    CASE
        WHEN inactive_days <= 90 THEN '0-90 Days'
        WHEN inactive_days <= 180 THEN '91-180 Days'
        WHEN inactive_days <= 365 THEN '181-365 Days'
        ELSE 'Above 365 Days'
    END AS inactivity_period,

    COUNT(*) AS total_customers

FROM customer_inactivity
GROUP BY
    CASE
        WHEN inactive_days <= 90 THEN '0-90 Days'
        WHEN inactive_days <= 180 THEN '91-180 Days'
        WHEN inactive_days <= 365 THEN '181-365 Days'
        ELSE 'Above 365 Days'
    END
ORDER BY
    MIN(inactive_days);

-- STEP 5.1: CUSTOMER COHORT ANALYSIS
-- Purpose: Identify each customer's first valid
--          completed service month.

WITH valid_completed_visits AS (
    SELECT
        customer_id,
        service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
      AND service_date IS NOT NULL
      AND registration_date IS NOT NULL
      AND service_date >= registration_date
),

customer_cohort AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(service_date))::DATE
            AS cohort_month
    FROM valid_completed_visits
    GROUP BY customer_id
)

SELECT
    customer_id,
    cohort_month
FROM customer_cohort
ORDER BY cohort_month, customer_id;


-- STEP 5.2: MONTHLY COHORT SIZE
-- Purpose: Calculate the number of customers
--          in each valid monthly cohort.

WITH customer_cohort AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(service_date))::DATE
            AS cohort_month
    FROM public.service_visits
    WHERE visit_status = 'Completed'
      AND service_date IS NOT NULL
      AND registration_date IS NOT NULL
      AND service_date >= registration_date
    GROUP BY customer_id
)

SELECT
    cohort_month,
    COUNT(DISTINCT customer_id) AS cohort_size
FROM customer_cohort
GROUP BY cohort_month
ORDER BY cohort_month;

-- STEP 5.3: MONTHLY COHORT RETENTION ANALYSIS
-- Purpose: Calculate monthly retention using
--          valid completed service visits.

WITH valid_completed_visits AS (
    SELECT
        customer_id,
        service_date,
        DATE_TRUNC('month', service_date)::DATE
            AS activity_month
    FROM public.service_visits
    WHERE visit_status = 'Completed'
      AND service_date IS NOT NULL
      AND registration_date IS NOT NULL
      AND service_date >= registration_date
),

customer_cohort AS (
    SELECT
        customer_id,
        MIN(activity_month) AS cohort_month
    FROM valid_completed_visits
    GROUP BY customer_id
),

customer_activity AS (
    SELECT DISTINCT
        v.customer_id,
        c.cohort_month,
        v.activity_month,
        (
            (EXTRACT(YEAR FROM v.activity_month) -
             EXTRACT(YEAR FROM c.cohort_month)) * 12
            +
            (EXTRACT(MONTH FROM v.activity_month) -
             EXTRACT(MONTH FROM c.cohort_month))
        )::INT AS cohort_index
    FROM valid_completed_visits v
    JOIN customer_cohort c
        ON v.customer_id = c.customer_id
),

cohort_size AS (
    SELECT
        cohort_month,
        COUNT(*) AS total_customers
    FROM customer_cohort
    GROUP BY cohort_month
),

monthly_retention AS (
    SELECT
        cohort_month,
        cohort_index,
        COUNT(DISTINCT customer_id) AS retained_customers
    FROM customer_activity
    GROUP BY cohort_month, cohort_index
)

SELECT
    m.cohort_month,
    s.total_customers,
    m.cohort_index,
    m.retained_customers,
    ROUND(
        m.retained_customers * 100.0 /
        NULLIF(s.total_customers, 0),
        2
    ) AS retention_percentage
FROM monthly_retention m
JOIN cohort_size s
    ON m.cohort_month = s.cohort_month
ORDER BY
    m.cohort_month,
    m.cohort_index;

-- STEP 5.4: COHORT RETENTION PIVOT TABLE
-- Purpose: Display valid monthly retention
--          percentages in a pivot-style table.

WITH valid_completed_visits AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', service_date)::DATE
            AS activity_month
    FROM public.service_visits
    WHERE visit_status = 'Completed'
      AND service_date IS NOT NULL
      AND registration_date IS NOT NULL
      AND service_date >= registration_date
),

customer_cohort AS (
    SELECT
        customer_id,
        MIN(activity_month) AS cohort_month
    FROM valid_completed_visits
    GROUP BY customer_id
),

customer_activity AS (
    SELECT DISTINCT
        v.customer_id,
        c.cohort_month,
        (
            (EXTRACT(YEAR FROM v.activity_month) -
             EXTRACT(YEAR FROM c.cohort_month)) * 12
            +
            (EXTRACT(MONTH FROM v.activity_month) -
             EXTRACT(MONTH FROM c.cohort_month))
        )::INT AS cohort_index
    FROM valid_completed_visits v
    JOIN customer_cohort c
        ON v.customer_id = c.customer_id
),

cohort_size AS (
    SELECT
        cohort_month,
        COUNT(*) AS total_customers
    FROM customer_cohort
    GROUP BY cohort_month
),

retention AS (
    SELECT
        a.cohort_month,
        a.cohort_index,
        ROUND(
            COUNT(DISTINCT a.customer_id) * 100.0 /
            NULLIF(s.total_customers, 0),
            2
        ) AS retention_percentage
    FROM customer_activity a
    JOIN cohort_size s
        ON a.cohort_month = s.cohort_month
    GROUP BY
        a.cohort_month,
        a.cohort_index,
        s.total_customers
)

SELECT
    cohort_month,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 0
    ) AS month_0,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 1
    ) AS month_1,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 2
    ) AS month_2,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 3
    ) AS month_3,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 4
    ) AS month_4,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 5
    ) AS month_5,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 6
    ) AS month_6,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 7
    ) AS month_7,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 8
    ) AS month_8,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 9
    ) AS month_9,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 10
    ) AS month_10,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 11
    ) AS month_11,

    MAX(retention_percentage) FILTER (
        WHERE cohort_index = 12
    ) AS month_12

FROM retention
GROUP BY cohort_month
ORDER BY cohort_month;

-- STEP 6.1: REPEAT CUSTOMER STATISTICAL ANALYSIS
-- Purpose: Compare service visit patterns between
--          one-time and repeat customers.

WITH customer_visit_count AS (
    -- Count completed visits for each customer
    SELECT
        customer_id,
        COUNT(*) AS total_visits
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
),

customer_groups AS (
    -- Classify customers into two groups
    SELECT
        customer_id,
        total_visits,
        CASE
            WHEN total_visits = 1 THEN 'One-Time Customer'
            ELSE 'Repeat Customer'
        END AS customer_group
    FROM customer_visit_count
)

-- Compare customer group statistics
SELECT
    customer_group,
    COUNT(*) AS total_customers,
    ROUND(AVG(total_visits), 2) AS average_visits,
    MIN(total_visits) AS minimum_visits,
    MAX(total_visits) AS maximum_visits,
    ROUND(STDDEV_SAMP(total_visits), 2) AS visits_std_deviation
FROM customer_groups
GROUP BY customer_group
ORDER BY customer_group;

-- STEP 6.2: PREPARE DATA FOR MANN-WHITNEY U TEST
-- Purpose: Export customer-level visit counts
--          for statistical testing in Python.

WITH customer_visit_count AS (
    -- Count completed service visits per customer
    SELECT
        customer_id,
        COUNT(*) AS total_visits
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
)

-- Prepare data for statistical testing
SELECT
    customer_id,
    total_visits,
    CASE
        WHEN total_visits = 1 THEN 'One-Time Customer'
        ELSE 'Repeat Customer'
    END AS customer_group
FROM customer_visit_count
ORDER BY customer_id;

-- STEP 6.3: PREPARE DATA FOR CHI-SQUARE TEST
-- Purpose: Prepare customer city and repeat
--          purchase status for statistical testing.

WITH ranked_customer_visits AS (
    -- Select one consistent city per customer
    SELECT
        customer_id,
        customer_city,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY service_date, visit_id
        ) AS row_num
    FROM public.service_visits
),

customer_city AS (
    -- Keep the city from the earliest recorded visit
    SELECT
        customer_id,
        customer_city
    FROM ranked_customer_visits
    WHERE row_num = 1
),

customer_visit_count AS (
    -- Count completed visits for each customer
    SELECT
        customer_id,
        COUNT(*) AS total_visits
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
)

-- Prepare customer city and repeat status
SELECT
    c.customer_id,
    c.customer_city,
    CASE
        WHEN v.total_visits = 1 THEN 'One-Time Customer'
        ELSE 'Repeat Customer'
    END AS customer_group
FROM customer_city c
JOIN customer_visit_count v
    ON c.customer_id = v.customer_id
ORDER BY c.customer_id;

-- STEP 6.4: VERIFY CHI-SQUARE CONTINGENCY TABLE
-- Purpose: Count one-time and repeat customers by city.

WITH ranked_customer_visits AS (
    SELECT
        customer_id,
        customer_city,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY service_date, visit_id
        ) AS row_num
    FROM public.service_visits
),

customer_city AS (
    SELECT
        customer_id,
        customer_city
    FROM ranked_customer_visits
    WHERE row_num = 1
),

customer_visit_count AS (
    SELECT
        customer_id,
        COUNT(*) AS total_visits
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
),

customer_status AS (
    SELECT
        c.customer_id,
        c.customer_city,
        CASE
            WHEN v.total_visits = 1 THEN 'One-Time'
            ELSE 'Repeat'
        END AS customer_group
    FROM customer_city c
    JOIN customer_visit_count v
        ON c.customer_id = v.customer_id
)

SELECT
    customer_city,
    COUNT(*) FILTER (
        WHERE customer_group = 'One-Time'
    ) AS one_time_customers,
    COUNT(*) FILTER (
        WHERE customer_group = 'Repeat'
    ) AS repeat_customers,
    COUNT(*) AS total_customers
FROM customer_status
GROUP BY customer_city
ORDER BY customer_city;

-- STEP 6.5: CHI-SQUARE TEST RESULT
-- Purpose: Document the statistical relationship between
--          customer city and repeat purchase status.

-- Chi-Square Test Results:
-- Chi-Square Statistic = 10.2793
-- Degrees of Freedom = 5
-- P-Value = 0.0677
-- Significance Level (Alpha) = 0.05

-- Interpretation:
-- Since the p-value (0.0677) is greater than
-- the significance level (0.05), the result
-- is not statistically significant.

-- Conclusion:
-- There is insufficient statistical evidence
-- to conclude that customer city is associated
-- with repeat purchase status.

-- STEP 7.1: FINAL DATABASE VALIDATION
-- Purpose: Verify the final database records
--          and check important data quality metrics.

SELECT
    COUNT(*) AS total_records,

    COUNT(DISTINCT visit_id) AS unique_visits,

    COUNT(DISTINCT customer_id) AS unique_customers,

    COUNT(*) FILTER (
        WHERE visit_status = 'Completed'
    ) AS completed_visits,

    COUNT(*) FILTER (
        WHERE visit_status = 'Cancelled'
    ) AS cancelled_visits,

    COUNT(*) FILTER (
        WHERE visit_status = 'No-show'
    ) AS no_show_visits,

    COUNT(*) FILTER (
        WHERE service_date < registration_date
    ) AS invalid_date_records,

    COUNT(*) FILTER (
        WHERE customer_id IS NULL
           OR service_date IS NULL
           OR visit_status IS NULL
    ) AS important_missing_records

FROM public.service_visits;

-- STEP 7.2: VERIFY DATABASE TABLE STRUCTURE
-- Purpose: Verify all columns and data types.

SELECT
    column_name,
    data_type,
    character_maximum_length,
    is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'service_visits'
ORDER BY ordinal_position;

-- STEP 7.3: FINAL PROJECT KPI SUMMARY
-- Purpose: Generate a summary of key business
--          and customer retention metrics.

WITH customer_visits AS (
    -- Count completed visits for each customer
    SELECT
        customer_id,
        COUNT(*) AS total_visits,
        MAX(service_date) AS last_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
    GROUP BY customer_id
),

reference_date AS (
    -- Find the latest completed service date
    SELECT MAX(service_date) AS latest_service_date
    FROM public.service_visits
    WHERE visit_status = 'Completed'
),

retention_metrics AS (
    -- Calculate repeat and churn metrics
    SELECT
        COUNT(*) AS completed_customers,

        COUNT(*) FILTER (
            WHERE total_visits = 1
        ) AS one_time_customers,

        COUNT(*) FILTER (
            WHERE total_visits > 1
        ) AS repeat_customers,

        COUNT(*) FILTER (
            WHERE last_service_date <
                  r.latest_service_date - INTERVAL '180 days'
        ) AS churned_customers

    FROM customer_visits
    CROSS JOIN reference_date r
)

-- Display final project KPI summary
SELECT
    (SELECT COUNT(*) FROM public.service_visits)
        AS total_records,

    (SELECT COUNT(DISTINCT customer_id)
     FROM public.service_visits)
        AS total_unique_customers,

    completed_customers,
    one_time_customers,
    repeat_customers,

    ROUND(
        repeat_customers * 100.0 /
        NULLIF(completed_customers, 0), 2
    ) AS repeat_customer_percentage,

    churned_customers,

    ROUND(
        churned_customers * 100.0 /
        NULLIF(completed_customers, 0), 2
    ) AS churn_rate_percentage,

    (SELECT COUNT(*)
     FROM public.service_visits
     WHERE service_date < registration_date)
        AS invalid_date_records

FROM retention_metrics;