-- 1. Вывести количество фильмов в каждой категории, отсортировать по убыванию.
SELECT
    c.name        AS category,
    COUNT(fc.film_id) AS film_count
FROM category c
JOIN film_category fc ON c.category_id = fc.category_id
GROUP BY c.name
ORDER BY film_count DESC;


-- 2. Вывести 10 актеров, чьи фильмы большего всего арендовали, отсортировать по убыванию.
SELECT
    a.first_name,
    a.last_name,
    COUNT(r.rental_id) AS rental_count
FROM actor a
JOIN film_actor  fa ON a.actor_id    = fa.actor_id
JOIN inventory   i  ON fa.film_id    = i.film_id
JOIN rental      r  ON i.inventory_id = r.inventory_id
GROUP BY a.actor_id, a.first_name, a.last_name
ORDER BY rental_count DESC
LIMIT 10;


-- 3. Вывести категорию фильмов, на которую потратили больше всего денег.
SELECT
    c.name       AS category,
    SUM(p.amount) AS total_amount
FROM category c
JOIN film_category fc ON c.category_id  = fc.category_id
JOIN inventory     i  ON fc.film_id     = i.film_id
JOIN rental        r  ON i.inventory_id = r.inventory_id
JOIN payment       p  ON r.rental_id    = p.rental_id
GROUP BY c.name
ORDER BY total_amount DESC
LIMIT 1;


-- 4. Вывести названия фильмов, которых нет в inventory. Написать запрос без использования оператора IN.
SELECT f.title
FROM film f
LEFT JOIN inventory i ON f.film_id = i.film_id
WHERE i.inventory_id IS NULL;


-- 5. Вывести топ 3 актеров, которые больше всего появлялись в фильмах в категории “Children”. 
--    Если у нескольких актеров одинаковое кол-во фильмов, вывести всех.
WITH actor_counts AS (
    SELECT
        a.actor_id,
        a.first_name,
        a.last_name,
        COUNT(fa.film_id)                                        AS film_count,
        DENSE_RANK() OVER (ORDER BY COUNT(fa.film_id) DESC)     AS rnk
    FROM actor a
    JOIN film_actor    fa ON a.actor_id     = fa.actor_id
    JOIN film_category fc ON fa.film_id     = fc.film_id
    JOIN category       c ON fc.category_id = c.category_id
    WHERE c.name = 'Children'
    GROUP BY a.actor_id, a.first_name, a.last_name
)
SELECT first_name, last_name, film_count
FROM actor_counts
WHERE rnk <= 3
ORDER BY film_count DESC;


-- 6. Вывести города с количеством активных и неактивных клиентов (активный — customer.active = 1). 
--    Отсортировать по количеству неактивных клиентов по убыванию.
SELECT
    ci.city,
    SUM(CASE WHEN cu.active = 1 THEN 1 ELSE 0 END) AS active_count,
    SUM(CASE WHEN cu.active = 0 THEN 1 ELSE 0 END) AS inactive_count
FROM city ci
JOIN address  a  ON ci.city_id    = a.city_id
JOIN customer cu ON a.address_id  = cu.address_id
GROUP BY ci.city
ORDER BY inactive_count DESC;


-- 7. Вывести категорию фильмов, у которой самое большое кол-во часов суммарной аренды в городах 
--    (customer.address_id в этом city), и которые начинаются на букву “a”. То же самое сделать для 
--    городов в которых есть символ “-”. Написать все в одном запросе.
WITH
rental_hours AS (
    SELECT
        ci.city,
        c.name AS category,
        SUM(EXTRACT(EPOCH FROM (r.return_date - r.rental_date)) / 3600) AS total_hours
    FROM category c
    JOIN film_category fc ON c.category_id  = fc.category_id
    JOIN inventory     i  ON fc.film_id     = i.film_id
    JOIN rental        r  ON i.inventory_id = r.inventory_id
    JOIN customer      cu ON r.customer_id  = cu.customer_id
    JOIN address       a  ON cu.address_id  = a.address_id
    JOIN city          ci ON a.city_id      = ci.city_id
    WHERE r.return_date IS NOT NULL
    GROUP BY ci.city, c.name
),
cities_a AS (
    SELECT
        'Cities starting with A' AS group_type,
        category,
        SUM(total_hours) AS total_hours,
        RANK() OVER (ORDER BY SUM(total_hours) DESC) AS rnk
    FROM rental_hours
    WHERE city ILIKE 'a%'
    GROUP BY category
),
cities_dash AS (
    SELECT
        'Cities with dash (-)' AS group_type,
        category,
        SUM(total_hours) AS total_hours,
        RANK() OVER (ORDER BY SUM(total_hours) DESC) AS rnk
    FROM rental_hours
    WHERE city LIKE '%-%'
    GROUP BY category
)
SELECT group_type, category, ROUND(total_hours::numeric, 2) AS total_hours
FROM cities_a   WHERE rnk = 1
UNION ALL
SELECT group_type, category, ROUND(total_hours::numeric, 2) AS total_hours
FROM cities_dash WHERE rnk = 1
ORDER BY group_type;
