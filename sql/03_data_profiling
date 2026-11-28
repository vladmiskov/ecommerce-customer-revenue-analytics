-- ==================================================================
-- CUSTOMER PROFILING
-- Аналіз структури клієнтської бази
-- ==================================================================

-- 1. Customers by Country
--
-- Мета:
-- Визначити географічний розподіл
-- зареєстрованих клієнтів.
--
-- Result:
-- 12 000 клієнтів із 17 країн.
-- Найбільше клієнтів зареєстровано у США (2 075)
-- та Великій Британії (1 504).
--
-- Висновок:
-- Клієнтська база охоплює декілька міжнародних ринків.
-- Географічний розподіл клієнтів не відображає
-- розподіл фактичних продажів.

SELECT
    COUNT(c.customer_id) AS customer_count,
    c.country
FROM customers c
GROUP BY c.country
ORDER BY customer_count DESC;


-- 2. Customers by Loyalty Tier
--
-- Мета:
-- Визначити розподіл клієнтів за рівнями лояльності.
--
-- Result:
-- NULL   : 5 296
-- bronze : 4 023
-- silver : 1 992
-- gold   : 689
--
-- Висновок:
-- 44,1% клієнтів не мають зазначеного рівня лояльності.
-- Серед визначених рівнів найбільш поширений bronze.
-- Причина відсутності loyalty_tier невідома.

SELECT
    COUNT(c.customer_id) AS customer_count,
    c.loyalty_tier,
    round(COUNT(c.customer_id)*100.0/SUM(COUNT(c.customer_id)) OVER (), 2)
FROM customers c
GROUP BY 2
ORDER BY customer_count DESC;


-- 3. Customers by Signup Year
--
-- Мета:
-- Дослідити розподіл реєстрацій клієнтів
-- за роками протягом 2023–2025 років.
--
-- Result:
-- 2023: 4 022
-- 2024: 4 059
-- 2025: 3 919
--
-- Висновок:
-- Кількість реєстрацій залишалася відносно
-- стабільною протягом досліджуваного періоду.
-- Найбільше клієнтів зареєструвалося у 2024 році.

SELECT
    COUNT(customer_id) AS customer_count,
    EXTRACT(YEAR FROM signup_date) AS year
FROM customers
GROUP BY EXTRACT(YEAR FROM signup_date)
ORDER BY year ASC;

