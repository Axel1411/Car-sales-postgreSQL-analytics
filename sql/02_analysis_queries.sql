/* ====================================================================
   CAR SALES ANALYSIS  |  PostgreSQL  |  9 tables, 2,912 sales
   Data   : 22 Jan 2023 - 31 Oct 2026 (synthetic practice data)
   Scope  : Chapters I, II and IV = 2026 (Jan-Oct).  Chapter III = all years,
            because repeat buying needs the full history.
   Rules  : revenue      = SUM(sale_price)  (already AFTER discount)
            gross profit = sale_price - cost_price
                           (before salaries, service and financing costs)
   Caveats: - 2026 has only 10 months, so year comparisons use Jan-Oct only.
            - Early 2023 was a ramp-up (3 cars in Jan, 18 in Feb vs 55-77 in a
              normal month), so 2023 is an understated baseline.
   Format : every query has  QUESTION / SCOPE / FINDING / CAUSE / ACTION.
            "CAUSE" = the likely reason. The data shows WHERE things changed,
            not WHY, so each cause is a hypothesis to test.
   ==================================================================== */


-- ====================================================================
-- CHAPTER I - COMPANY PERFORMANCE (for the General Manager)
-- ====================================================================

-- 1.1  How big and how profitable is the business in 2026?
-- QUESTION: How many cars did we sell, and what were revenue and gross profit?
-- SCOPE   : 2026, Jan-Oct.
-- FINDING : 635 cars, IDR 196.2 bn revenue, IDR 28.3 bn gross profit
--           = a 14.4% margin (12.6% across all years).
--           Profit per car is about IDR 44.6M, versus 37.7M over all years.
-- CAUSE   : The margin has risen every year (10.9% in 2023, 11.7%, 13.3%, then
--           14.4% in 2026) and the average price per car is about IDR 309M.
-- ACTION  : Use these as the baseline for every other number. The business sells
--           fewer cars (see 4.1) but earns more on each one.
SELECT COUNT(*)                          AS cars_sold,
       SUM(s.sale_price)                 AS revenue,
       SUM(s.sale_price - v.cost_price)  AS gross_profit
FROM sales s
JOIN vehicles v ON v.vehicle_id = s.vehicle_id
WHERE EXTRACT(YEAR FROM s.sale_date) = 2026;


-- 1.2  Is revenue growing? (same months, every year)
-- QUESTION: How did revenue change each year?
-- SCOPE   : Jan-Oct of each year (2026 only has these months).
-- FINDING : Revenue (IDR bn): 171.3 (2023), 188.7 (2024), 199.9 (2025), 196.2 (2026)
--           = +10.2%, +5.9%, -1.9% year on year. Cars sold: 580, 628, 675, 635.
-- CAUSE   : The 2023 baseline is too low. January 2023 had only 3 cars and
--           February 18, because the data starts mid-ramp-up. Using Feb-Oct
--           only, growth is +0.9%, +2.9%, -1.1%.
-- ACTION  : Do not report "+10% growth". The honest story is a plateau since
--           2023 and a small decline in 2026. A fairer window is months 4-10
--           (change the filter to BETWEEN 4 AND 10). See Chapter IV for why 2026 fell.
SELECT EXTRACT(YEAR FROM sale_date)::int AS sale_year,
       COUNT(*)                          AS cars_sold,
       SUM(sale_price)                   AS revenue_jan_oct
FROM sales
WHERE EXTRACT(MONTH FROM sale_date) <= 10
GROUP BY 1
ORDER BY 1;


-- 1.3  Which brands carry the business?
-- QUESTION: Which 5 brands earn the most revenue, and how profitable are they?
-- SCOPE   : 2026, Jan-Oct.
-- FINDING : Toyota 48.2 bn (142 cars, 14.8% margin), Suzuki 26.0 bn (13.8%),
--           Hyundai 23.3 bn (15.0%), Mitsubishi 20.2 bn (14.4%), Honda 18.1 bn (14.4%).
--           Together 69% of revenue, Toyota alone 24.6%.
-- CAUSE   : Volume. Toyota sells the most cars (142). Margins sit in a narrow
--           band (13.8-15.0%), so revenue rank mostly follows unit sales.
-- ACTION  : Stock and promotion decisions should follow volume, margin does not
--           separate the top brands. Watch the dependence on Toyota. Suzuki has
--           the lowest margin of the five.
SELECT b.brand_name,
       COUNT(s.sale_id)  AS total_sales,
       SUM(s.sale_price) AS total_revenue,
       ROUND(100.0 * SUM(s.sale_price - v.cost_price) / SUM(s.sale_price), 1) AS margin_pct
FROM sales s
JOIN vehicles v    ON v.vehicle_id = s.vehicle_id
JOIN car_models cm ON cm.model_id  = v.model_id
JOIN brands b      ON b.brand_id   = cm.brand_id
WHERE EXTRACT(YEAR FROM s.sale_date) = 2026
GROUP BY b.brand_name
ORDER BY total_revenue DESC
LIMIT 5;


-- 1.3b  Which brands are the most and least profitable? (added: no LIMIT, ranked by margin)
-- QUESTION: Which brand has the best profit margin?
-- SCOPE   : 2026, Jan-Oct, all 10 brands.
-- FINDING : Best: Mazda 15.8% (only 12 cars), BYD 15.7% (33 cars), Hyundai 15.0% (75).
--           Worst: Daihatsu 11.6% (79 cars). Company average is 14.4%.
-- CAUSE   : Daihatsu sells the cheapest cars (about IDR 173M on average against
--           about 300M company-wide), which leaves less margin per car.
-- ACTION  : Hyundai and BYD combine real volume with high margin, so they are the
--           growth candidates. Treat Mazda's rank with caution: 12 cars is a small
--           sample. A revenue drop at Daihatsu costs less profit than the same
--           drop at Hyundai or BYD.
SELECT b.brand_name,
       COUNT(*)          AS cars_sold,
       SUM(s.sale_price) AS revenue,
       ROUND(100.0 * SUM(s.sale_price - v.cost_price) / SUM(s.sale_price), 1) AS margin_pct
FROM sales s
JOIN vehicles v    ON v.vehicle_id = s.vehicle_id
JOIN car_models cm ON cm.model_id  = v.model_id
JOIN brands b      ON b.brand_id   = cm.brand_id
WHERE EXTRACT(YEAR FROM s.sale_date) = 2026
GROUP BY b.brand_name
ORDER BY margin_pct DESC;


-- 1.4  Is there a busy season?
-- QUESTION: Which months sell the most cars?
-- SCOPE   : 2026, Jan-Oct.
-- FINDING : May 77 cars, March 75, October 73, weakest is September with 45
--           (IDR 13.6 bn). The range is 45-77 with no clear seasonal pattern.
-- CAUSE   : One year cannot prove seasonality. In full years 2024 and 2025 the
--           monthly average was flat, between 55 and 72 cars. September in
--           those years averaged about 66, so September 2026 (45) is unusually low.
-- ACTION  : Do not plan promotions around a "season". Investigate September 2026
--           specifically (stock shortage? fewer staff? a pricing change?).
SELECT EXTRACT(MONTH FROM s.sale_date)::int AS sales_month,
       COUNT(*)                             AS car_sold,
       SUM(s.sale_price)                    AS revenue_per_month
FROM sales s
WHERE EXTRACT(YEAR FROM s.sale_date) = 2026
GROUP BY 1
ORDER BY car_sold DESC;


-- ====================================================================
-- CHAPTER II - DEALERSHIPS AND SALES TEAM (for the Sales Manager)
-- ====================================================================

-- 2.1  Does one dealership dominate?
-- QUESTION: Which dealerships earn the most revenue, and what share of the total?
-- SCOPE   : 2026, Jan-Oct, 12 dealerships (an even split would be 8.3% each).
-- FINDING : Bekasi Sentosa Auto leads with 9.8% (IDR 19.3 bn), then Tangerang Maju
--           Motor 9.4% and Jakarta Pusat Motor 9.3%. Surabaya Jaya Auto is last at
--           6.9% (IDR 13.6 bn). The top outlet earns 1.4x the bottom one.
-- CAUSE   : The network is made of similar-sized outlets, so no single one carries
--           the company. Surabaya stands out: over all years it ranks 2nd (9.1%),
--           but in 2026 it is last.
-- ACTION  : Low concentration risk. Investigate Surabaya's fall first (staffing,
--           stock, local competition). Share what the top outlets do differently.
SELECT d.dealership_name,
       SUM(s.sale_price) AS total_revenue,
       ROUND(100.0 * SUM(s.sale_price) / SUM(SUM(s.sale_price)) OVER (), 1) AS pct_of_total
FROM sales s
JOIN vehicles v    ON v.vehicle_id    = s.vehicle_id
JOIN dealerships d ON d.dealership_id = v.dealership_id
WHERE EXTRACT(YEAR FROM s.sale_date) = 2026
GROUP BY d.dealership_name
ORDER BY total_revenue DESC;


-- 2.2  Who are the best salespeople?
-- QUESTION: Who are the top 10 salespeople by revenue?
-- SCOPE   : 2026, Jan-Oct, 46 employees made at least one sale.
-- FINDING : #1 Arif Pratama (Medan Utama Motor) IDR 7.07 bn, 23 cars, 3.6% of
--           revenue, #2 Eko Lubis (Jakarta Pusat Motor) 6.97 bn, #3 Andi Rahayu
--           (Bekasi Sentosa Auto) 6.74 bn. The top 10 hold 31.8% of revenue.
-- CAUSE   : Volume. The top 10 sold 18-24 cars each, against an average of 13.8
--           (range 2-24). Nobody holds more than 3.6%, so results are spread out.
-- ACTION  : No dependence on a single star. Use the top 10 for peer coaching, and
--           check the bottom (as few as 2 cars: new hires or part-year?). Ranking by
--           revenue ignores targets and tenure, so add those before using it for
--           bonuses. NOTE: some names appear twice (e.g. two "Dian Wijaya"), which
--           is why this groups by employee_id and shows the dealership.
SELECT e.employee_id,
       e.full_name       AS employee_name,
       d.dealership_name AS from_dealership,
       SUM(s.sale_price) AS total_revenue,
       ROUND(100.0 * SUM(s.sale_price) / SUM(SUM(s.sale_price)) OVER (), 1) AS pct_of_total
FROM sales s
JOIN employees e   ON e.employee_id   = s.employee_id
JOIN dealerships d ON d.dealership_id = e.dealership_id
WHERE EXTRACT(YEAR FROM s.sale_date) = 2026
GROUP BY e.employee_id, e.full_name, d.dealership_name
ORDER BY total_revenue DESC
LIMIT 10;


-- 2.3  Which sales channel works best, and where do discounts go?
-- QUESTION: Which channel sells the most, and which gives the biggest discounts?
-- SCOPE   : 2026, Jan-Oct.
-- FINDING : Showroom 376 cars, IDR 114.9 bn (58.6% of revenue), discount 3.59%.
--           Exhibition 148 cars, 46.6 bn (23.7%), discount 3.77% (avg IDR 12.3M).
--           Online 111 cars, 34.7 bn (17.7%), discount 3.44%.
-- CAUSE   : The showroom is the main sales floor. Discounts barely differ between
--           channels (a gap of 0.33 points), so the discount policy is applied
--           consistently.
-- ACTION  : No channel is leaking margin through discounts. Online is the smallest
--           channel, so it is the growth opportunity. Exhibitions give the largest
--           discounts, but event costs are not in the data, so profitability cannot
--           be judged from here.
SELECT sales_channel,
       COUNT(*)                    AS cars_sold,
       SUM(sale_price)             AS total_revenue_per_channel,
       ROUND(AVG(discount_amount)) AS avg_discount_per_car,
       ROUND(100.0 * SUM(discount_amount) / SUM(sale_price + discount_amount), 2) AS discount_pct_of_list
FROM sales
WHERE EXTRACT(YEAR FROM sale_date) = 2026
GROUP BY sales_channel
ORDER BY total_revenue_per_channel DESC;


-- ====================================================================
-- CHAPTER III - CUSTOMERS (for Marketing / CRM). Scope: ALL YEARS.
-- ====================================================================

-- 3.1  Who are our customers?
-- QUESTION: How many customers are individuals and how many are companies?
-- SCOPE   : All years, all 2,200 registered customers.
-- FINDING : 1,954 individuals (88.8%) and 246 companies (11.2%). Of the 2,200
--           registered, 1,622 have bought, so 578 never did.
-- CAUSE   : The business is mainly retail. The 578 who never bought are leads that
--           registered but did not convert.
-- ACTION  : Aim most marketing at individuals. Follow up the 578 non-buyers: they
--           are the cheapest growth source, because they already know the company.
SELECT customer_type,
       COUNT(*) AS registered_customers
FROM customers
GROUP BY customer_type;


-- 3.2  Do customers come back?
-- QUESTION: What share of buyers bought more than once?
-- SCOPE   : All years, the 1,622 customers who bought at least one car.
-- FINDING : 863 of 1,622 bought more than once = 53.2%.
-- CAUSE   : Customers return to buy again (replacement, additional or family cars,
--           and company fleets). Repeat buying is a form of loyalty.
-- ACTION  : Retention is a strength. Protect it with after-sales contact and offers
--           to existing owners, which cost less than winning new customers.
WITH purchases AS (
  SELECT customer_id, COUNT(*) AS cars_bought
  FROM sales
  GROUP BY customer_id
)
SELECT COUNT(*)                                AS buyers,
       COUNT(*) FILTER (WHERE cars_bought > 1) AS repeat_buyers,
       ROUND(100.0 * COUNT(*) FILTER (WHERE cars_bought > 1)
             / COUNT(*), 1)                    AS repeat_pct
FROM purchases;


-- 3.3  Who spends more per car?
-- QUESTION: How much does each customer type spend per car?
-- SCOPE   : All years.
-- FINDING : Individuals IDR 301.3M per car (2,587 cars), companies IDR 286.8M
--           (325 cars). Individuals pay about 5% more per car.
-- CAUSE   : Possibly fleet pricing or cheaper models chosen by companies. This data
--           does not prove either, so check discount % by customer type.
-- ACTION  : Companies are not a premium segment, and at 11% of customers they are a
--           small one. A dedicated corporate push is only worth it if fleet volume
--           can be grown.
SELECT c.customer_type,
       COUNT(*)                  AS cars,
       ROUND(AVG(s.sale_price))  AS avg_spend_per_car
FROM customers c
JOIN sales s ON s.customer_id = c.customer_id
GROUP BY c.customer_type;


-- ====================================================================
-- CHAPTER IV - WHY DID 2026 REVENUE FALL? (for the General Manager)
-- ====================================================================

-- 4.1  Which brands drove the decline?
-- QUESTION: Which brands gained or lost revenue against the same months of 2025?
-- SCOPE   : Jan-Oct 2025 vs Jan-Oct 2026.
-- FINDING : Total revenue fell IDR 3.7 bn (199.9 to 196.2 bn, -1.9%) because cars
--           sold fell from 675 to 635 (-5.9%), while the average price rose from
--           about IDR 296M to 309M. Biggest falls: Daihatsu -5.5 bn (117 to 79 cars),
--           Mitsubishi -3.4 bn (70 to 61), Toyota -2.5 bn (156 to 142). Gains:
--           Hyundai +3.3 bn, BYD +2.9 bn, Nissan +2.6 bn.
-- CAUSE   : A volume problem concentrated in a few brands. Daihatsu and Mitsubishi
--           lost about 8.9 bn, and the three growing brands won back about 8.8 bn.
--           Sales are shifting away from the cheapest brand (Daihatsu) toward
--           Hyundai, BYD and Nissan, which helps explain the higher average price.
-- ACTION  : Look at Daihatsu and Mitsubishi first (stock, pricing, competition) and
--           protect the growth of Hyundai, BYD and Nissan. This shows where sales
--           fell, not why, so confirm the reason before acting.
SELECT b.brand_name,
       COUNT(*) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2025)          AS cars_2025,
       COUNT(*) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2026)          AS cars_2026,
       SUM(s.sale_price) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2025) AS rev_2025,
       SUM(s.sale_price) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2026) AS rev_2026,
       SUM(s.sale_price) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2026)
     - SUM(s.sale_price) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2025) AS revenue_change
FROM sales s
JOIN vehicles v   ON v.vehicle_id = s.vehicle_id
JOIN car_models m ON m.model_id   = v.model_id
JOIN brands b     ON b.brand_id   = m.brand_id
WHERE EXTRACT(MONTH FROM s.sale_date) <= 10
  AND EXTRACT(YEAR  FROM s.sale_date) IN (2025, 2026)
GROUP BY b.brand_name
ORDER BY revenue_change;


-- 4.2  Which Daihatsu models fell? (added: drill-down of the biggest decliner)
-- QUESTION: Inside Daihatsu, which models lost sales?
-- SCOPE   : Jan-Oct 2025 vs Jan-Oct 2026, Daihatsu only.
-- FINDING : Sigra 61 to 36 cars (revenue 8.7 to 5.1 bn), Ayla 30 to 19 (4.1 to 2.6 bn).
--           Terios barely moved (26 to 24). Sigra and Ayla explain about IDR 5.1 bn
--           of the 5.5 bn Daihatsu decline.
-- CAUSE   : The loss is in the two cheapest, entry-level models. Possible reasons:
--           price competition, thin stock, or buyers moving to other brands such
--           as Hyundai or Nissan. The data cannot say which.
-- ACTION  : Check whether unsold Sigra and Ayla stock is building up
--           (vehicles.status = 'In Stock') and compare their prices with rival
--           entry-level models before deciding to discount or reorder.
SELECT m.model_name,
       COUNT(*) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2025)          AS cars_2025,
       COUNT(*) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2026)          AS cars_2026,
       SUM(s.sale_price) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2025) AS rev_2025,
       SUM(s.sale_price) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2026) AS rev_2026,
       SUM(s.sale_price) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2026)
     - SUM(s.sale_price) FILTER (WHERE EXTRACT(YEAR FROM s.sale_date) = 2025) AS revenue_change
FROM sales s
JOIN vehicles v   ON v.vehicle_id = s.vehicle_id
JOIN car_models m ON m.model_id   = v.model_id
JOIN brands b     ON b.brand_id   = m.brand_id
WHERE b.brand_name = 'Daihatsu'
  AND EXTRACT(MONTH FROM s.sale_date) <= 10
  AND EXTRACT(YEAR  FROM s.sale_date) IN (2025, 2026)
GROUP BY m.model_name
ORDER BY revenue_change;