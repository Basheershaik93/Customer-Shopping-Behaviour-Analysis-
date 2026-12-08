## 🔍 Data Profiling: Key Insights

As a first step, I profiled the raw dataset with `ydata-profiling` to understand its structure and quality before any cleaning or analysis.

### Dataset Overview
| Metric | Value |
|---|---|
| Rows (customers) | 3,900 |
| Columns | 18 (5 numeric, 10 categorical, 3 boolean) |
| Missing cells | 37 (0.1%) |
| Duplicate rows | 0 |

### Data Quality
- **Very clean overall.** There are no duplicate rows, and the only missing values are 37 in `Review Rating` (~0.9%). I plan to impute these with the median, grouped by product category.
- **Customer ID is unique.** All 3,900 values are distinct and run 1 to 3,900, so it works as a primary key. It carries no analytical meaning.
- **Redundant labels in `Frequency of Purchases`.** "Fortnightly" and "Bi-Weekly" mean the same thing, as do "Quarterly" and "Every 3 Months". I will standardize these, which reduces 7 categories to 5.
- **`Discount Applied` and `Promo Code Used` are identical.** Both have the same split (57% False / 43% True) and a correlation of 0.999. One of them is redundant and can be dropped.
- **`Item Purchased` is nested inside `Category`.** There are 25 items across 4 categories, with a correlation of 0.997. They are a hierarchy, not independent variables.

### Customer Profile
- **Gender:** 68% Male, 32% Female.
- **Age:** 18 to 70, mean 44, median 44, roughly evenly spread across ages.
- **Subscription:** only 27% of customers are subscribed.
- **Location:** 50 US states, each with 2% to 2.5% of customers, so no single state dominates.

### Purchase Behavior
- **Purchase amount** ranges from $20 to $100, with a mean of about $59.76 and a median of $60. The distribution is nearly flat, not bell-shaped.
- **Category mix:** Clothing 44.5%, Accessories 31.8%, Footwear 15.4%, Outerwear 8.3%.
- **Item popularity is balanced.** The top items (Blouse, Pants, Jewelry) each hold only ~4.4%.
- **Size:** M 45%, L 27%, S 17%, XL 11%.
- **Season is balanced** at ~25% each. Spring is slightly highest (25.6%) and Summer slightly lowest (24.5%).
- **Review rating** ranges from 2.5 to 5.0, with a mean of 3.75 and a median of 3.8. There are no ratings below 2.5.
- **Previous purchases** range from 1 to 50, with a mean of about 25.
- **Shipping** is spread evenly across 6 options (~16% to 17% each), with Free Shipping slightly highest at 17.3%.
- **Payment** is also spread evenly across 6 methods (~16% to 17% each). PayPal is slightly highest at 17.4%.
- **Purchase frequency** is evenly spread across all 7 labels (~14% each).

### Correlation Findings
- Customer ID shows a very high association with Gender (0.96), Discount Applied (0.96) and Subscription Status (0.94). This is an **artifact of how the file is ordered**, not a real relationship. The early rows are all Male, subscribed and discounted, and the late rows are all Female, unsubscribed and not discounted. I'll exclude Customer ID from any correlation or modeling work.
- Gender is moderately associated with Discount/Promo use (0.60) and Subscription Status (0.42). These are worth testing properly in the analysis.
- Age, Purchase Amount, Previous Purchases and Review Rating show almost no correlation with each other.

### Cleaning Plan / Next Steps
1. Impute the 37 missing `Review Rating` values.
2. Standardize the `Frequency of Purchases` labels.
3. Drop one of `Discount Applied` / `Promo Code Used`.
4. Create age groups (e.g., 18–25, 26–35, 36–50, 51–70) for segmentation.
5. Explore revenue by category and season, subscriber vs non-subscriber spend, and the effect of discounts on purchase amount.

## 🧹 Step 2: Data Cleaning & Feature Engineering
| Step | Action | Reason |
|---|---|---|
| Missing values | Filled 37 missing `review_rating` values with the **median of each product category** | Keeps category-level rating patterns and is robust to outliers |
| Duplicates | Checked with `df.duplicated()` | None found |
| Column names | Converted to lowercase snake_case; renamed `purchase_amount_(usd)` to `purchase_amount` | Consistent, SQL-friendly names |
| Age segmentation | Created `age_group` with quartile-based bins (`pd.qcut`) | Enables demographic comparison |
| Purchase frequency | Created `purchase_frequency_days` (Weekly=7, Fortnightly/Bi-Weekly=14, Monthly=30, Quarterly/Every 3 Months=90, Annually=365) | Converts text labels into a numeric field and merges duplicate labels |
| Redundant column | Verified `discount_applied == promo_code_used` for all rows, then dropped `promo_code_used` | Removes duplicate information |
| Database load | Loaded the cleaned data into PostgreSQL table `customer` | Ready for SQL analysis |

**Result:** 3,900 rows × 19 columns, no missing values, no duplicates.

## 📁 Repository Structure

├── Data_Profiling.ipynb # Profiling report generation
├── Data_cleaning.ipynb # Cleaning & feature engineering
├── customer_shopping_behavior.csv
├── customer_shopping_behavior.html # Full profiling report
└── README.md

## 📊 Step 3: SQL Analysis
Eight business questions were answered in PostgreSQL. Total revenue in the dataset is **$233,081**, with an average purchase of **$59.76**.

### 1. Revenue share by category and season
*Techniques: GROUP BY, window function for percentage of total.*
- **Clothing leads in every season** and contributes about 45% of total revenue, followed by Accessories (32%), Footwear (15%) and Outerwear (8%).
- Clothing's share is highest in Spring (47.2%) and lowest in Summer (41.4%). Accessories peak in Summer (34.1%).
- Outerwear stays at about 8% in every season, including Winter, which is unusual for real retail data and suggests the dataset is synthetic.

### 2. Top 3 items per category by revenue
*Techniques: CTE, aggregation, `ROW_NUMBER() OVER (PARTITION BY ...)`.*

| Category | #1 | #2 | #3 |
|---|---|---|---|
| Clothing | Blouse ($10,410) | Shirt ($10,332) | Dress ($10,320) |
| Accessories | Jewelry ($10,010) | Sunglasses ($9,649) | Belt ($9,635) |
| Footwear | Shoes ($9,240) | Sandals ($9,200) | Boots ($9,018) |
| Outerwear | Coat ($9,275) | Jacket ($9,249) | n/a (only 2 items) |

- Gaps between the top items are very small, so they are close contenders, not clear winners.
- An item's rank depends mostly on how often it is bought, since average spend per item is about $60 everywhere.

### 3. Subscribers vs non-subscribers
*Techniques: GROUP BY, aggregate functions.*

| Group | Customers | Avg purchase | Avg rating | Avg previous purchases |
|---|---|---|---|---|
| Non-subscribers | 2,847 | $59.87 | 3.75 | 25.08 |
| Subscribers | 1,053 | $59.49 | 3.75 | 26.08 |

- Only **27%** of customers are subscribed.
- Subscribers do **not** spend more and do not rate higher. They have about one more previous purchase on average.

### 4. Impact of discounts
*Techniques: conditional aggregation (`CASE WHEN`) inside `SUM` and `AVG`.*

| Category | Orders | % with discount | Avg (discounted) | Avg (full price) |
|---|---|---|---|---|
| Outerwear | 324 | 44.44% | $55.32 | $58.66 |
| Accessories | 1,240 | 43.79% | $58.49 | $60.89 |
| Footwear | 599 | 43.24% | $61.80 | $59.08 |
| Clothing | 1,737 | 42.08% | $59.75 | $60.22 |

- About 43% of all orders used a discount, and no category relies on discounts much more than the others (42% to 44%).
- Discounted orders are slightly **lower** on average in three of four categories (Footwear is the exception). Overall, the gap is under $1 (about $59.3 vs $60.1).
- Discounts do not appear to increase spend per order. The data cannot show whether they bring in extra orders, since each row is a single purchase.

### 5. High revenue but below-average rating
*Techniques: CTEs, benchmark comparison with CROSS JOIN.*

| Item | Category | Orders | Revenue | Avg rating |
|---|---|---|---|---|
| Blouse | Clothing | 171 | $10,410 | 3.68 |
| Shirt | Clothing | 169 | $10,332 | 3.62 |
| Pants | Clothing | 171 | $10,090 | 3.72 |
| Scarf | Accessories | 157 | $9,561 | 3.71 |
| Shorts | Clothing | 157 | $9,433 | 3.71 |

- Benchmarks: average item revenue is $9,323 and average item rating is 3.75.
- The rating gaps are tiny (3.62 to 3.72 vs 3.75), so no item is a serious problem. Blouse and Shirt are the top revenue items with the lowest ratings and are worth monitoring.

### 6. Customer value segments (low / medium / high spenders)
*Techniques: `NTILE`, CTE, conditional percentages.*

| Segment | Customers | Spend range | Avg age | % subscribed | % discounted |
|---|---|---|---|---|---|
| Low | 1,300 | $20 to $45 | 44.3 | 27.2% | 43.5% |
| Medium | 1,300 | $46 to $73 | 43.7 | 26.9% | 43.3% |
| High | 1,300 | $73 to $100 | 44.2 | 26.9% | 42.2% |

- The three segments look almost identical in age, subscription and discount use. Spending level is not explained by these traits.

### 7. Pareto analysis
*Techniques: `NTILE`, CTE, share of total.*
- The top 20% of customers (780) contribute **30.99%** of revenue ($72,242 of $233,081).
- This is far from the typical 80/20 pattern. Revenue is spread broadly, and the business does not depend on a small group of big spenders.

### 8. Spend by age group and gender
*Techniques: two-level GROUP BY, comparison with the overall average.*

| Age group | Gender | Customers | Avg spend | Diff. from overall |
|---|---|---|---|---|
| Teenage | Female | 325 | $61.98 | +2.21 |
| Teenage | Male | 703 | $59.75 | -0.02 |
| Adult | Female | 300 | $59.20 | -0.57 |
| Adult | Male | 642 | $59.53 | -0.23 |
| Middle-aged | Female | 333 | $59.48 | -0.29 |
| Middle-aged | Male | 653 | $60.32 | +0.56 |
| Senior | Female | 290 | $60.29 | +0.53 |
| Senior | Male | 654 | $58.53 | -1.23 |

- Most groups are within $1 of the overall average. The largest gaps (Teenage females +$2.21, Senior males -$1.23) are small relative to the typical variation in spend.

---

## 💡 Key Takeaways So Far
1. **Clothing and Accessories drive about 77% of revenue**, and Clothing leads in every season.
2. **Customer attributes explain very little.** Subscription, discount use, age and gender show only small differences in spend and satisfaction.
3. **Discounts are not increasing order value.** They are applied evenly (~43%) and discounted orders are slightly lower on average.
4. **Revenue is broadly distributed.** There is no small group of customers carrying the business.
5. **Item performance depends on how often an item is bought,** not on its price, because average spend per item is about $60 everywhere.

## 🧪 Step 4: Hypothesis Testing (in progress)
The small differences found in SQL will be tested to see which, if any, are statistically significant (α = 0.05).

| # | Question | Test |
|---|---|---|
| 1 | Do subscribers spend more per purchase than non-subscribers? | Independent t-test / Mann-Whitney U |
| 2 | Does a discount change the purchase amount? | Independent t-test / Mann-Whitney U |
| 3 | Does average spend differ across categories? | One-way ANOVA / Kruskal-Wallis |
| 4 | Is gender associated with subscription status? | Chi-square test of independence |
| 5 | Is gender associated with discount usage? | Chi-square test of independence |
| 6 | Is age correlated with purchase amount? | Pearson / Spearman correlation |

## ⚠️ Notes & Limitations
- Several variables are close to uniformly distributed (purchase amount, age, ratings, category shares across seasons), so the dataset is likely **synthetic**. Findings demonstrate the analytical method and should not be treated as real-world business conclusions.
- Each row is one purchase, so questions about customer lifetime value or repeat behavior cannot be answered directly.
- Database credentials are not stored in this repo (use environment variables).


## 🚀 Next Steps
- [ ] Hypothesis testing on key business questions
- [ ] Visualization and final insights

## 🧪 Step 4: Hypothesis Testing

SQL showed only small differences between groups. To find out which differences are real and which are chance, six hypothesis tests were run in Python (`scipy`) on the 3,900 customers, with a significance level of **α = 0.05**. Because six tests were run, a stricter **Bonferroni cutoff (0.05 / 6 ≈ 0.0083)** was also checked.

For each comparison of two groups, a Welch t-test was the main test and Mann-Whitney U was used as a cross-check that doesn't assume a normal shape. Both gave the same conclusion every time.

### Results Summary

| # | Question | Test | p-value | Effect size | Result |
|---|---|---|---|---|---|
| 1 | Do subscribers spend differently from non-subscribers? | Welch t-test | 0.660 | Cohen's d = -0.016 | ❌ Not significant |
| 2 | Does a discount change the purchase amount? | Welch t-test | 0.266 | Cohen's d = -0.036 | ❌ Not significant |
| 3 | Does spend differ across the 4 categories? | One-way ANOVA | 0.225 | Eta² = 0.001 | ❌ Not significant |
| 4 | Is gender linked to subscription status? | Chi-square | < 0.001 | Cramér's V = 0.417 | ✅ Significant |
| 5 | Is gender linked to discount use? | Chi-square | < 0.001 | Cramér's V = 0.595 | ✅ Significant |
| 6 | Is age correlated with purchase amount? | Pearson correlation | 0.515 | r = -0.010 | ❌ Not significant |

Each result was checked with a second test (Mann-Whitney U, Kruskal-Wallis, Spearman) and gave the same conclusion.

### Detailed Findings

**Test 1: Subscription and spend**
- Subscribers (1,053) average **$59.49**; non-subscribers (2,847) average **$59.87**.
- Difference: **-$0.37** (95% range: -$2.04 to +$1.29). The range includes zero.
- **Conclusion:** no evidence that subscribers spend more. The subscription does not raise spend per purchase.

**Test 2: Discounts and spend**
- Discounted orders (1,677) average **$59.28**; full-price orders (2,223) average **$60.13**.
- Difference: **-$0.85** (95% range: -$2.35 to +$0.65). The range includes zero.
- **Conclusion:** discounts do not raise the purchase amount. The slightly lower average for discounted orders is within normal random variation.

**Test 3: Category and spend**
- ANOVA p = 0.225 and Kruskal-Wallis p = 0.220.
- Eta² = 0.0011, so category explains only **about 0.1%** of the differences in spend.
- **Conclusion:** customers spend about the same in Clothing, Accessories, Footwear and Outerwear. Categories differ in how often they are bought, not in how much each purchase is worth.

**Test 4 and Test 5: Gender, subscription and discounts**

| Gender | Customers | Subscribed | Received a discount |
|---|---|---|---|
| Female | 1,248 | **0 (0%)** | **0 (0%)** |
| Male | 2,652 | 1,053 (39.7%) | 1,677 (63.2%) |

- Both tests are highly significant (p < 0.001), with a strong association (Cramér's V = 0.42 for subscription, 0.60 for discounts).
- **All subscribers and all discounted orders are male. No female customer has either.**
- This is a complete split, not a gradual tendency. It is more likely a feature of how the dataset was built (or a business rule) than natural customer behavior, so it should be confirmed with the data source before drawing conclusions.
- Because of this, the earlier SQL profile of subscribers and discount users reflects male customers only.

**Test 6: Age and spend**
- Pearson r = **-0.010** (p = 0.515) and Spearman r = **-0.010** (p = 0.514).
- **Conclusion:** no relationship. Younger and older customers spend the same.

### 🔑 Key Findings
1. **Spend per purchase is the same everywhere.** Subscription, discount use, category and age all show no significant difference in purchase amount. All the p-values are above 0.2, and all the effect sizes are tiny.
2. **Discounts and subscriptions don't raise order value.** Neither group spends more, so any benefit would have to come from more frequent buying or loyalty, which this dataset can't show.
3. **The differences are small, not just undetected.** With about 3,900 customers, the subscription test can rule out a difference larger than roughly $2 (about 3% of average spend), so "no effect" is a meaningful result here.
4. **The only strong pattern is a data pattern, not a behavior.** Subscriptions and discounts exist only for male customers (0 of 1,248 women). It should be verified with the data source and treated with care in any recommendation.
5. **Business implication:** since discounts don't lift spend per order and are used on 63% of male orders, they may be giving away margin without raising order value. A test of whether discounts increase order *frequency* would need data over time.

### ⚠️ Limitations
- "Not significant" means no evidence of a difference was found, not proof the groups are identical.
- The tests compare spend per purchase only. They can't measure repeat buying, customer lifetime value or retention.
- The near-uniform distributions and the complete gender split suggest the data is synthetic, so these results demonstrate the method more than real-world behavior.

## 🚀 Next Steps
- [ ] Visualization and final insights
