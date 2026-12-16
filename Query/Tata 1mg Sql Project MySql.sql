use tata1mg_db;

-# 1 - total orders, delivered order, revenue, avg order value of act 2026

select count(order_id ) total_orders from orders
where year(order_datetime) = 2026 and month(order_datetime) = 10;

select count(order_id) deliverd_order from orders where order_status = "Delivered"
and year(order_datetime) = 2026 and month(order_datetime) = 10;
select sum(order_value) revenue from orders 
where order_status = "Delivered" and year(order_datetime) = 2026 and month(order_datetime) = 10;

select round(sum(order_value)/count(order_id),2) aov from orders
where year(order_datetime) = 2026 and month(order_datetime) = 10;

-- 2 - top 10 cities by total orders, % share of these cities to total orders

select * from customers;
select * from cities;

select cities.city_name,
count(orders.order_id) total_orders, 
concat(round((count(orders.order_id) / (select count(order_id) from orders))*100,2), "%")
from cities
join customers on cities.city_id = customers.city_id
join orders on customers.customer_id = orders.customer_id
group by cities.city_name
order by total_orders desc limit 10;

-- 3 - for each express cities find the percent of express oreder delivered after 60 min

with cte1 as (select cities.city_name, timestampdiff(minute, orders.order_datetime, orders.delivered_datetime) as minutes_taken
from cities join customers
using (city_id)
join orders
using(customer_id)
where orders.delivery_type = "Express"
)

select city_name,
count(minutes_taken) express_order, 
round((sum(minutes_taken > 60)/ count(minutes_taken))*100,2) percent_of_late_express_order from cte1
group by city_name
order by percent_of_late_express_order desc;

# 4 -- compare fever and cold sales in sep-oct 2026 with
#sep - oct 2025, yoy growth

select * from products;
select * from orders;
select * from order_items;

with cte1 as (select cities.region,
orders.order_datetime,
order_items.quantity*order_items.unit_price as sales
from cities join customers
using (city_id)
join orders
using(customer_id)
join order_items
using(order_id)
join products
using(product_id)
where products.category = "Fever & Cold"
and order_items.item_status = "fulfilled"
and orders.order_status = "Delivered"),

cte2025 as (select region, sum(sales) sales_25
from cte1
where order_datetime >= "2025-09-01" and order_datetime <="2025-10-31"
group by region),

cte2026 as (select region, sum(sales) sales_26
from cte1
where order_datetime >= "2026-09-01" and order_datetime <="2026-10-31"
group by region)

select cte2025.region, cte2025.sales_25, cte2026.sales_26,
round(((cte2026.sales_26-cte2025.sales_25)/cte2025.sales_25)*100,2) yoy
from cte2025 join cte2026
using(region)
order by yoy desc;

# 5 -- Count fever-panel test bookings per city per week since Aug 2026. Flag weeks that jumped more than 50% over the previous week.

WITH weekly AS (
    SELECT
        c.city_name,
        YEARWEEK(b.booking_datetime, 3) AS yr_wk,
        COUNT(*) AS bookings
    FROM lab_bookings AS b
    JOIN lab_tests AS t
        ON t.test_id = b.test_id
    JOIN phlebotomists AS ph
        ON ph.phlebotomist_id = b.phlebotomist_id
    JOIN cities AS c
        ON c.city_id = ph.city_id
    WHERE t.test_category = 'Fever Panel'
      AND b.booking_datetime >= '2026-08-01'
    GROUP BY c.city_name, YEARWEEK(b.booking_datetime, 3)
),

wow AS (
    SELECT
        *,
        LAG(bookings) OVER (
            PARTITION BY city_name
            ORDER BY yr_wk
        ) AS prev_week
    FROM weekly
)

SELECT
    city_name,
    yr_wk,
    prev_week,
    bookings,
    ROUND(
        100.0 * (bookings - prev_week) / NULLIF(prev_week, 0),
        1
    ) AS wow_growth_pct
FROM wow
WHERE bookings >= 15
  AND prev_week > 0
  AND (bookings - prev_week) / prev_week > 0.5
ORDER BY yr_wk, city_name;


# 6 -- For Sep–Oct 2026, list Fever & Cold products marked Out of Stock, with orders affected and units lost, by city.


SELECT
    c.city_name,
    p.product_name,
    COUNT(DISTINCT oi.order_id) AS orders_affected,
    SUM(oi.quantity) AS units_lost
FROM order_items oi
JOIN orders o
    ON o.order_id = oi.order_id
JOIN products p
    ON p.product_id = oi.product_id
JOIN customers cu
    ON cu.customer_id = o.customer_id
JOIN cities c
    ON c.city_id = cu.city_id
WHERE oi.item_status = 'Out of Stock'
  AND p.category = 'Fever & Cold'
  AND o.order_datetime >= '2026-09-01'
  AND o.order_datetime < '2026-11-01'
GROUP BY
    c.city_name,
    p.product_name
HAVING COUNT(DISTINCT oi.order_id) >= 5
ORDER BY
    orders_affected DESC;

# 7 -- Rank phlebotomists within each city by completed collections. Return ranks 1 to 3, including ties.


WITH perf AS (
    SELECT
        c.city_name,
        ph.phlebotomist_name,
        SUM(CASE
            WHEN b.collection_status = 'Collected' THEN 1
            ELSE 0
        END) AS collected,
        SUM(CASE
            WHEN b.collection_status = 'Missed' THEN 1
            ELSE 0
        END) AS missed
    FROM lab_bookings b
    JOIN phlebotomists ph
        ON ph.phlebotomist_id = b.phlebotomist_id
    JOIN cities c
        ON c.city_id = ph.city_id
    GROUP BY
        c.city_name,
        ph.phlebotomist_id,
        ph.phlebotomist_name
),
ranked AS (
    SELECT *,
        DENSE_RANK() OVER (
            PARTITION BY city_name
            ORDER BY collected DESC
        ) AS rnk
    FROM perf
)
SELECT
    city_name,
    rnk,
    phlebotomist_name,
    collected,
    missed
FROM ranked
WHERE rnk <= 3
ORDER BY city_name, rnk;

# 8 -- By category, find items switched to a cheaper generic, the % switched, and total customer savings.


SELECT
    bought.category,
    COUNT(*) AS total_items,

    SUM(
        CASE
            WHEN oi.substituted_from_product_id IS NOT NULL
            THEN 1
            ELSE 0
        END
    ) AS switched_items,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN oi.substituted_from_product_id IS NOT NULL
                THEN 1
                ELSE 0
            END
        ) / COUNT(*),
        2
    ) AS switched_pct,

    ROUND(
        SUM(
            (original.selling_price - oi.unit_price)
            * oi.quantity
        ),
        2
    ) AS customer_savings

FROM order_items oi

JOIN products bought
    ON bought.product_id = oi.product_id

LEFT JOIN products original
    ON original.product_id = oi.substituted_from_product_id

WHERE oi.item_status = 'Fulfilled'

GROUP BY bought.category

ORDER BY customer_savings DESC;

# 9--Pune’s express problem: which hour of the day has the highest average delivery time

	SELECT
    HOUR(o.order_datetime) AS order_hour,
    ROUND(
        AVG(TIMESTAMPDIFF(
            MINUTE,
            o.order_datetime,
            o.delivered_datetime
        )), 2
    ) AS avg_delivery_minutes
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
JOIN cities ci
    ON c.city_id = ci.city_id
WHERE ci.city_name = 'Pune'
    AND o.delivery_type = 'Express'
    AND o.order_status = 'Delivered'
GROUP BY HOUR(o.order_datetime)
ORDER BY avg_delivery_minutes DESC
LIMIT 1;

# 10 --Which acquisition channel brings customers with the highest average order value?

SELECT
    c.acquisition_channel,
    ROUND(AVG(o.order_value), 2) AS avg_order_value,
    COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY c.acquisition_channel
ORDER BY avg_order_value DESC;

#11 Which lab tests have the highest share of Missed or Rescheduled collections?

SELECT lt.test_name,
    COUNT(lb.booking_id) AS total_bookings,
    SUM(
        CASE
            WHEN lb.collection_status IN ('Missed', 'Rescheduled')
            THEN 1
            ELSE 0
        END
    ) AS missed_rescheduled,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN lb.collection_status IN ('Missed', 'Rescheduled')
                THEN 1
                ELSE 0
            END
        ) / COUNT(lb.booking_id), 2
    ) AS missed_rescheduled_percentage
FROM lab_tests lt
JOIN lab_bookings lb
    ON lt.test_id = lb.test_id
GROUP BY lt.test_id, lt.test_name
ORDER BY missed_rescheduled_percentage DESC;

SELECT
    lt.test_name,
    COUNT(lb.booking_id) AS total_bookings,
    SUM(
        CASE
            WHEN lb.collection_status IN ('Missed', 'Rescheduled')
            THEN 1
            ELSE 0
        END
    ) AS missed_rescheduled,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN lb.collection_status IN ('Missed', 'Rescheduled')
                THEN 1
                ELSE 0
            END
        ) / COUNT(lb.booking_id), 2
    ) AS missed_rescheduled_percentage
FROM lab_tests lt
JOIN lab_bookings lb
    ON lt.test_id = lb.test_id
GROUP BY lt.test_id, lt.test_name
ORDER BY missed_rescheduled_percentage DESC;

# 12 Which customers bought Diabetes medicines 3+ times but ordered nothing in October 2026?

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT o.order_id) AS diabetes_orders
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
JOIN order_items oi
    ON o.order_id = oi.order_id
JOIN products p
    ON oi.product_id = p.product_id
WHERE p.category = 'Diabetes'
    AND oi.item_status = 'Fulfilled'
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(DISTINCT o.order_id) >= 3
    AND NOT EXISTS (
        SELECT 1
        FROM orders o2
        WHERE o2.customer_id = c.customer_id
            AND o2.order_datetime >= '2026-10-01'
            AND o2.order_datetime < '2026-11-01'
    )
ORDER BY diabetes_orders DESC;

# 13 - Are COD orders cancelled more often than UPI or card orders?

SELECT
    payment_mode,
    COUNT(*) AS total_orders,
    SUM(
        CASE
            WHEN order_status = 'Cancelled'
            THEN 1
            ELSE 0
        END
    ) AS cancelled_orders,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN order_status = 'Cancelled'
                THEN 1
                ELSE 0
            END
        ) / COUNT(*), 2
    ) AS cancellation_percentage
FROM orders
WHERE payment_mode IN ('COD', 'UPI', 'Card')
GROUP BY payment_mode
ORDER BY cancellation_percentage DESC;