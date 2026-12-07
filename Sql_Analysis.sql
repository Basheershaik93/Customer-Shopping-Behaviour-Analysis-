SELECT * FROM customer limit 10;

-- 1) Revenue share by category and season. What share of total revenue does each 
--category contribute, and how does it change by season? 
SELECT 
    category,
    season,
    SUM(purchase_amount) AS revenue,
    -- 1. Share of overall total revenue across the entire dataset
    ROUND(
        100.0 * SUM(purchase_amount)::numeric / SUM(SUM(purchase_amount)) OVER (), 
        2
    ) AS pct_of_total_revenue,
    -- 2. Share of revenue within each specific season (shows seasonal shifts)
    ROUND(
        100.0 * SUM(purchase_amount)::numeric / SUM(SUM(purchase_amount)) OVER (PARTITION BY season), 
        2
    ) AS pct_within_season
FROM customer
GROUP BY category, season
ORDER BY season, pct_within_season DESC;


-- 2) Top 3 items per category by revenue. 
WITH revenue_per_item AS (
   SELECT item_purchased,category,
   SUM(purchase_amount) AS revenue_per_item
   FROM  customer
   GROUP BY item_purchased,category
),
 TOP_3_ITEM AS (
    SELECT *,
	DENSE_RANK()OVER(PARTITION BY category ORDER BY revenue_per_item DESC) AS RN
	FROM revenue_per_item
 )
SELECT item_purchased,category,revenue_per_item
FROM top_3_item
WHERE RN <= 3

--3) Subscribers vs non-subscribers. How do average 
-- spend, review rating and previous purchases compare? 
SELECT subscription_status,ROUND(AVG(purchase_amount)::NUMERIC,2) AS AVERAGE_PURCHASE,
       ROUND(AVG(review_rating)::NUMERIC,2) AS average_review,
	   ROUND(AVG(previous_purchases)::NUMERIC,2) AS AVERAGE_previous_purchases,
	   COUNT(*) AS total_customer
FROM customer
GROUP BY subscription_status

-- 4) Impact of discounts. Do discounted orders have a different 
-- average purchase amount, and which categories rely on discounts most? 
SELECT
    category,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN discount_applied = 'Yes' THEN 1 ELSE 0 END) AS discounted_orders,
    ROUND(100.0 * SUM(CASE WHEN discount_applied = 'Yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_discounted,
    ROUND(AVG(CASE WHEN discount_applied = 'Yes' THEN purchase_amount END)::numeric, 2) AS avg_purchase_discounted,
    ROUND(AVG(CASE WHEN discount_applied = 'No' THEN purchase_amount END)::numeric, 2) AS avg_purchase_full_price
FROM customer
GROUP BY category
ORDER BY pct_discounted DESC;

-- 5) High revenue but low rating. Which items earn above-average revenue 
--but below-average ratings? These are your problem products. 

WITH item_stats AS (
    SELECT
        item_purchased,
        category,
        SUM(purchase_amount) AS total_revenue,
        ROUND(AVG(review_rating)::numeric, 2) AS avg_rating,
        COUNT(*) AS total_orders
    FROM customer
    GROUP BY item_purchased, category
),
benchmarks AS (
    SELECT
        AVG(total_revenue) AS avg_item_revenue,
        AVG(avg_rating) AS avg_item_rating
    FROM item_stats
)
SELECT
    i.item_purchased,
    i.category,
    i.total_orders,
    i.total_revenue,
    i.avg_rating,
    ROUND(b.avg_item_revenue::numeric, 2) AS benchmark_revenue,
    ROUND(b.avg_item_rating::numeric, 2) AS benchmark_rating
FROM item_stats i
CROSS JOIN benchmarks b
WHERE i.total_revenue > b.avg_item_revenue
  AND i.avg_rating < b.avg_item_rating
ORDER BY i.total_revenue DESC;

-- 6)Customer value segments. Split customers into high, medium 
--and low spenders by quartile and profile each 
--(age group, subscription share, discount use). 

WITH ranked_customers AS (
    SELECT *,
           NTILE(3) OVER (ORDER BY purchase_amount) AS spend_group
    FROM customer
)
SELECT
    CASE spend_group
        WHEN 1 THEN 'Low'
        WHEN 2 THEN 'Medium'
        ELSE 'High'
    END AS spender_type,
    COUNT(*) AS customers,
    MIN(purchase_amount) AS lowest_spend,
    MAX(purchase_amount) AS highest_spend,
    ROUND(AVG(age)::numeric, 1) AS avg_age,
    ROUND(100.0 * SUM(CASE WHEN subscription_status = 'Yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_subscribed,
    ROUND(100.0 * SUM(CASE WHEN discount_applied = 'Yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_discounted
FROM ranked_customers
GROUP BY spend_group
ORDER BY spend_group;
-- 7)Pareto analysis. What share of revenue comes from the top 20% of customers?
WITH ranked_customers AS (
    SELECT customer_id,
           purchase_amount,
           NTILE(5) OVER (ORDER BY purchase_amount DESC) AS fifth
    FROM customer
)
SELECT
    COUNT(*) AS top_customers,
    SUM(purchase_amount) AS top_revenue,
    (SELECT SUM(purchase_amount) FROM customer) AS total_revenue,
    ROUND(100.0 * SUM(purchase_amount) / (SELECT SUM(purchase_amount) FROM customer), 2) AS pct_of_revenue
FROM ranked_customers
WHERE fifth = 1;
-- 8) Spend by age group and gender, including 
--how far each group is from the overall average. 
SELECT
    age_group,
    gender,
    COUNT(*) AS customers,
    ROUND(AVG(purchase_amount)::numeric, 2) AS avg_spend,
    ROUND((SELECT AVG(purchase_amount) FROM customer)::numeric, 2) AS overall_avg,
    ROUND((AVG(purchase_amount) - (SELECT AVG(purchase_amount) FROM customer))::numeric, 2) AS difference_from_overall
FROM customer
GROUP BY age_group, gender
ORDER BY MIN(age), gender;