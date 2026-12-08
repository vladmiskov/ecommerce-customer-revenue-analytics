
/*
====================================================================
PROJECT: E-Commerce Customer & Revenue Analysis
DATABASE: ecommerce_analysis
FILE: 02_data_quality.sql

DESCRIPTION:
Перевірка цілісності даних, повноти платіжної інформації
та обмежень, які можуть впливати на бізнес-метрики.

DATA PERIOD: 2023-01-01 — 2025-12-31
DATA SOURCE: Synthetic E-Commerce Dataset

ANALYSIS:
1. Referential Integrity
2. Multiple Payment Records
3. Missing Payment Records
4. Financial Impact Assessment
5. Missing Order Items
6. Returns Data Validation
7. Data Quality Findings & Analytical Decisions
IMPORTANT:
Відсутність запису в payments не є доказом
того, що замовлення фактично не було оплачене.

====================================================================
*/

-- ==================================================================
-- 0. COMPREHENSIVE DATA VALIDATION
-- Первинні ключі, зовнішні ключі, NULL та перевірка фінального JOIN
-- ==================================================================

-- 0.1. PRIMARY KEY VALIDATION
-- Для кожної таблиці перевіряються NULL та дублікати первинного ключа.
-- Очікуваний результат для обох типів перевірки: issue_count = 0.

SELECT 'categories.category_id' AS checked_column, 'NULL values' AS check_type,
       COUNT(*) AS issue_count
FROM categories WHERE category_id IS NULL
UNION ALL
SELECT 'categories.category_id', 'Duplicates', COUNT(*)
FROM (SELECT category_id FROM categories GROUP BY category_id HAVING COUNT(*) > 1) x
UNION ALL
SELECT 'customers.customer_id', 'NULL values', COUNT(*) FROM customers WHERE customer_id IS NULL
UNION ALL
SELECT 'customers.customer_id', 'Duplicates', COUNT(*)
FROM (SELECT customer_id FROM customers GROUP BY customer_id HAVING COUNT(*) > 1) x
UNION ALL
SELECT 'products.product_id', 'NULL values', COUNT(*) FROM products WHERE product_id IS NULL
UNION ALL
SELECT 'products.product_id', 'Duplicates', COUNT(*)
FROM (SELECT product_id FROM products GROUP BY product_id HAVING COUNT(*) > 1) x
UNION ALL
SELECT 'orders.order_id', 'NULL values', COUNT(*) FROM orders WHERE order_id IS NULL
UNION ALL
SELECT 'orders.order_id', 'Duplicates', COUNT(*)
FROM (SELECT order_id FROM orders GROUP BY order_id HAVING COUNT(*) > 1) x
UNION ALL
SELECT 'order_items.order_item_id', 'NULL values', COUNT(*) FROM order_items WHERE order_item_id IS NULL
UNION ALL
SELECT 'order_items.order_item_id', 'Duplicates', COUNT(*)
FROM (SELECT order_item_id FROM order_items GROUP BY order_item_id HAVING COUNT(*) > 1) x
UNION ALL
SELECT 'payments.payment_id', 'NULL values', COUNT(*) FROM payments WHERE payment_id IS NULL
UNION ALL
SELECT 'payments.payment_id', 'Duplicates', COUNT(*)
FROM (SELECT payment_id FROM payments GROUP BY payment_id HAVING COUNT(*) > 1) x
UNION ALL
SELECT 'returns.return_id', 'NULL values', COUNT(*) FROM returns WHERE return_id IS NULL
UNION ALL
SELECT 'returns.return_id', 'Duplicates', COUNT(*)
FROM (SELECT return_id FROM returns GROUP BY return_id HAVING COUNT(*) > 1) x
ORDER BY checked_column, check_type;


-- 0.2. FOREIGN KEY / RELATIONSHIP VALIDATION
-- Перевіряються всі шість зв'язків, використаних у фінальному JOIN.
-- Очікуваний результат: issue_count = 0 для кожного зв'язку.

SELECT 'orders.customer_id -> customers.customer_id' AS relationship,
       COUNT(*) AS issue_count
FROM orders o LEFT JOIN customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT 'order_items.order_id -> orders.order_id', COUNT(*)
FROM order_items oi LEFT JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'order_items.product_id -> products.product_id', COUNT(*)
FROM order_items oi LEFT JOIN products p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL
UNION ALL
SELECT 'products.category_id -> categories.category_id', COUNT(*)
FROM products p LEFT JOIN categories c ON p.category_id = c.category_id
WHERE c.category_id IS NULL
UNION ALL
SELECT 'payments.order_id -> orders.order_id', COUNT(*)
FROM payments p LEFT JOIN orders o ON p.order_id = o.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'returns.order_item_id -> order_items.order_item_id', COUNT(*)
FROM returns r LEFT JOIN order_items oi ON r.order_item_id = oi.order_item_id
WHERE oi.order_item_id IS NULL;


-- ==================================================================
-- 1. REFERENTIAL INTEGRITY
-- Перевірка цілісності зв'язків між таблицями
-- ==================================================================


-- 1.1. Order items without matching orders
--
-- Мета:
-- Перевірити, чи існують товарні позиції без
-- відповідного замовлення в таблиці orders.
--
-- Result: 0 records.
-- Висновок: порушень зв'язку не виявлено.

SELECT
    oi.order_item_id,
    oi.order_id
FROM order_items oi
LEFT JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;


-- 1.2. Payments without matching orders
--
-- Мета:
-- Перевірити, чи існують платіжні записи без
-- відповідного замовлення.
--
-- Result: 0 records.
-- Висновок: порушень зв'язку не виявлено.

SELECT
    p.payment_id,
    p.order_id
FROM payments p
LEFT JOIN orders o
    ON p.order_id = o.order_id
WHERE o.order_id IS NULL;



-- ==================================================================
-- 2. MULTIPLE PAYMENT RECORDS
-- Аналіз замовлень із кількома платіжними записами
-- ==================================================================


-- 2.1. Orders with multiple payment records
--
-- Мета:
-- Знайти замовлення, для яких існує більше одного
-- запису в таблиці payments.
--
-- Result:
-- 5 230 замовлень мають по 2 платіжні записи.
--
-- Висновок:
-- Один order_id може відповідати кільком payment_id.
-- Це не означає, що замовлення було оплачено двічі.
--
-- Подальший крок:
-- Перевірити статуси платіжних операцій перед
-- розрахунком фінансових показників.

SELECT
    p.order_id,
    COUNT(p.payment_id) AS payment_count
FROM payments p
GROUP BY
    p.order_id
HAVING COUNT(p.payment_id) > 1
ORDER BY
    payment_count DESC;


-- 2.2. Payment status combinations
--
-- Мета:
-- Перевірити, які статуси мають два платіжні
-- записи одного замовлення.
--
-- Result:
-- 5 230 замовлень мають одночасно
-- один failed та один captured платіж.
--
-- Висновок:
-- Усі замовлення з двома платіжними записами
-- мають комбінацію failed + captured.
--
-- Це узгоджується з повторною спробою оплати,
-- але порядок платіжних операцій ще не перевірено.

SELECT
    order_id,
    COUNT(*) FILTER (WHERE status = 'failed') AS payment_failed,
    COUNT(*) FILTER (WHERE status = 'captured') AS payment_captured
FROM payments
GROUP BY order_id
HAVING COUNT(*) FILTER (WHERE status = 'failed') = 1
   AND COUNT(*) FILTER (WHERE status = 'captured') = 1;

--2.3. Orders with failed payments only

SELECT
    order_id,
    COUNT(*) FILTER (WHERE status = 'failed') AS payment_failed,
    COUNT(*) FILTER (WHERE status = 'captured') AS payment_captured
FROM payments
GROUP BY order_id
HAVING COUNT(*) FILTER (WHERE status = 'failed') = 1
   AND COUNT(*) FILTER (WHERE status = 'captured') = 0;

-- 22 замовлення мають лише невдалу спробу оплати
-- без жодного підтвердженого платежу.

-- 2.4. Multiple Captured Payments per Order

-- Мета:
-- Перевірити, чи існують замовлення з декількома
-- підтвердженими платежами зі статусом captured.
-- Такі дублікати можуть призвести до повторення
-- товарних рядків після JOIN із order_items.

SELECT
    order_id,
    COUNT(*) AS captured_payment_count
FROM payments
WHERE status = 'captured'
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Result: 0 records.
-- Висновок:
-- Замовлень із декількома captured-платежами
-- не виявлено.

-- ==================================================================
-- 3. MISSING PAYMENT RECORDS
-- Аналіз замовлень без платіжних записів
-- ==================================================================


-- 3.1. All orders without payment records
--
-- Мета:
-- Знайти всі замовлення, для яких немає
-- відповідних записів у таблиці payments.
--
-- Result:
-- 230 замовлень із 90 000 (приблизно 0.26%).
--
-- Висновок:
-- Платіжна інформація для цих замовлень відсутня.
-- Неможливо підтвердити або спростувати факт оплати.

SELECT
    o.order_id,
    o.status,
    o.ordered_at,
    o.shipped_at
FROM orders o
LEFT JOIN payments p
    ON o.order_id = p.order_id
WHERE p.payment_id IS NULL
ORDER BY
    o.ordered_at;



-- 3.2. Missing payment records by business group
--
-- Мета:
-- Розподілити 230 замовлень без платіжних записів
-- на дві групи відповідно до їхнього статусу.
--
-- GROUP 1: CANCELLED / RETURNED
-- Статуси: cancelled, returned.
-- 21 замовлення.
--
-- GROUP 2: UNCONFIRMED PAYMENT STATUS
-- Статуси: delivered, shipped, processing.
-- 209 замовлень.
--
-- Важливо:
-- GROUP 1 не означає підтверджену відсутність доходу.
-- GROUP 2 не означає підтверджену відсутність оплати.
--
-- Це аналітична класифікація, а не встановлений
-- фактичний результат платіжних операцій.

SELECT
    CASE
        WHEN o.status IN ('cancelled', 'returned')
            THEN 'Cancelled / Returned'
        WHEN o.status IN ('delivered', 'shipped', 'processing')
            THEN 'Unconfirmed Payment Status'
        ELSE 'Other'
    END AS payment_data_group,
    COUNT(o.order_id) AS order_count
FROM orders o
LEFT JOIN payments p
    ON o.order_id = p.order_id
WHERE p.payment_id IS NULL
GROUP BY
    1
ORDER BY
    order_count DESC;



-- 3.3. Missing payment records by status
--
-- Мета:
-- Перевірити розподіл замовлень без платежів
-- за початковими статусами.
--
-- Results:
-- delivered  : 175
-- shipped    : 22
-- processing : 12
-- cancelled  : 12
-- returned   : 9
--
-- Total: 230 orders.

SELECT
    o.status,
    COUNT(o.order_id) AS order_count
FROM orders o
LEFT JOIN payments p
    ON o.order_id = p.order_id
WHERE p.payment_id IS NULL
GROUP BY
    o.status
ORDER BY
    order_count DESC;



-- 3.4. Missing payment records by year
--
-- Мета:
-- Перевірити, чи відсутність платіжних записів
-- обмежується лише останнім періодом датасету.
--
-- Results:
-- 2023: 67 orders
-- 2024: 75 orders
-- 2025: 88 orders
--
-- Висновок:
-- Замовлення без платіжних записів присутні
-- протягом усього періоду дослідження.
--
-- Отже, відсутність платежів неможливо пояснити
-- виключно незавершеними операціями наприкінці 2025 року.

SELECT
    EXTRACT(YEAR FROM o.ordered_at)::int AS order_year,
    o.status,
    COUNT(o.order_id) AS order_count
FROM orders o
LEFT JOIN payments p
    ON o.order_id = p.order_id
WHERE p.payment_id IS NULL
GROUP BY
    EXTRACT(YEAR FROM o.ordered_at)::int,
    o.status
ORDER BY
    order_year,
    order_count DESC;




-- ==================================================================
-- 4. FINANCIAL IMPACT ASSESSMENT
-- Оцінка вартості замовлень із невизначеною оплатою
-- ==================================================================


-- 4.1. Перевірка пропусків у фінансових полях
--
-- Мета:
-- Переконатися у відсутності NULL у полях,
-- які використовуються у фінансових розрахунках.
--
-- NULL у виразі quantity * unit_price - discount_amount
-- призведе до NULL-результату, який SUM() не врахує.
--
-- Результати попередньої перевірки:
-- Пропусків у зазначених полях не виявлено.


-- Перевірка полів таблиці order_items

SELECT
    COUNT(*) FILTER (WHERE quantity IS NULL) AS null_quantity,
    COUNT(*) FILTER (WHERE unit_price IS NULL) AS null_unit_price,
    COUNT(*) FILTER (WHERE discount_amount IS NULL) AS null_discount_amount
FROM order_items;


-- Перевірка поля amount таблиці payments

SELECT
    COUNT(*) FILTER (WHERE amount IS NULL) AS null_amount
FROM payments;


-- 4.2. Order value with unconfirmed payment status
--
-- Мета:
-- Оцінити вартість замовлень зі статусами
-- delivered, shipped та processing,
-- для яких відсутні платіжні записи.
--
-- Загальна кількість у групі: 209 замовлень.
--
-- Формула:
-- Order Value = SUM(quantity * unit_price - discount_amount)
--
-- Результати:
-- 207 замовлень із товарними позиціями.
-- Total Order Value: 21 037.65
--
-- Два замовлення не потрапили до розрахунку,
-- оскільки не мають відповідних товарних позицій.
--
-- Важливо:
-- Розрахована сума відображає вартість товарів
-- у замовленнях із невизначеним платіжним статусом.
--
-- Вона НЕ є підтвердженою сумою неоплачених
-- замовлень, фінансовим збитком або Revenue.
--
-- Припущення:
-- discount_amount — загальна знижка на товарну позицію.


SELECT
    COUNT(DISTINCT o.order_id) AS order_count,
    SUM(
        oi.quantity * oi.unit_price - oi.discount_amount
    ) AS total_order_value
FROM orders o
LEFT JOIN payments p
    ON o.order_id = p.order_id
INNER JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE p.payment_id IS NULL
  AND o.status IN ('delivered', 'shipped', 'processing');


-- ==================================================================
-- 5. ORDERS WITHOUT ORDER ITEMS
-- ==================================================================

-- 5.1.Відсутні позиції в замовленнях — у розрізі статусів замовлень
--
-- Results: 
-- 1 242 замовлення (1,38% від усіх замовлень).

SELECT
    o.status,
    COUNT(o.order_id) AS orders_without_items
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
WHERE oi.order_item_id IS NULL
GROUP BY o.status;


-- 5.2. Замовлення без товарів, але з підтвердженою оплатою
--
-- Results:
-- 1 240 замовлень.

SELECT
    o.status,
    COUNT(DISTINCT o.order_id) AS orders_with_captured_payments
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
INNER JOIN payments p ON o.order_id = p.order_id
WHERE oi.order_item_id IS NULL
  AND p.status = 'captured'
GROUP BY o.status;


-- ====================================================================
-- 6. RETURNS DATA VALIDATION
-- ====================================================================


-- 6.1. Returns without matching order items
--
-- Мета:
-- Перевірити, чи існують записи повернень без
-- відповідних товарних позицій у order_items.
--
-- Result: 0 records.
-- Висновок: порушень зв'язку не виявлено.

SELECT
    r.return_id,
    r.order_item_id
FROM returns r
LEFT JOIN order_items oi
    ON r.order_item_id = oi.order_item_id
WHERE oi.order_item_id IS NULL;

 
-- 6.2. Refund Amount Validation
--
-- Мета:
-- Перевірити наявність нульових, від'ємних
-- або відсутніх сум повернень.
--
-- Result: 0 records.
-- Висновок: усі суми повернень додатні.
-- Значення NULL не виявлено.

SELECT COUNT(*)
FROM returns
WHERE refund_amount <= 0
   OR refund_amount IS NULL;


-- 6.3. Refund Amount vs Order Item Value
--
-- Мета:
-- Перевірити, чи перевищує сума повернення
-- вартість товарної позиції з урахуванням знижки.
--
-- Result:
-- 1 849 повернень перевищують вартість товарної
-- позиції після застосування знижки.

SELECT
    r.return_id,
    r.refund_amount,
    oi.quantity,
    oi.unit_price,
    oi.discount_amount,
    (oi.quantity * oi.unit_price - oi.discount_amount) AS item_value
FROM returns r
INNER JOIN order_items oi
    ON r.order_item_id = oi.order_item_id
WHERE r.refund_amount >
      (oi.quantity * oi.unit_price - oi.discount_amount);


-- 6.4. Refund Amount Calculation Validation
--
-- Мета:
-- Перевірити, чи дорівнює сума повернення
-- повній вартості товарної позиції без знижки.
--
-- Result:
-- 12 000 повернень відповідають повній
-- вартості товарної позиції без знижки.
--
-- Висновок:
-- У всіх записах refund_amount розрахований
-- без урахування discount_amount.

SELECT COUNT(*)
FROM returns r
INNER JOIN order_items oi
    ON r.order_item_id = oi.order_item_id
WHERE r.refund_amount = oi.quantity * oi.unit_price;


-- 6.5. Returns with Discounted Order Items
--
-- Мета:
-- Перевірити кількість повернень товарних позицій,
-- для яких застосовувалася знижка.
--
-- Result:
-- 1 849 повернень мають додатний discount_amount.
--
-- Висновок:
-- Кількість повернень зі знижкою збігається
-- з кількістю випадків перевищення вартості
-- товарної позиції після знижки.

SELECT COUNT(*)
FROM returns r
INNER JOIN order_items oi
    ON r.order_item_id = oi.order_item_id
WHERE oi.discount_amount > 0;

-- 6.6. Multiple Return Records per Order Item

-- Мета:
-- Перевірити, чи існують товарні позиції
-- з декількома записами повернення.
-- Такі дублікати можуть призвести до повторення
-- товарних рядків після JOIN із returns.

SELECT
    order_item_id,
    COUNT(*) AS return_record_count
FROM returns
GROUP BY order_item_id
HAVING COUNT(*) > 1;

-- Result: 0 records.
-- Висновок:
-- Товарних позицій із декількома записами
-- повернення не виявлено.


/*
====================================================================
7. DATA QUALITY FINDINGS & ANALYTICAL DECISIONS
====================================================================

FINDING 01 — REFERENTIAL INTEGRITY

Не виявлено записів у order_items або payments,
які посилаються на неіснуючі замовлення.


FINDING 02 — MULTIPLE PAYMENT RECORDS

5 230 замовлень мають по два записи в payments.

Усі 5 230 замовлень мають однакову комбінацію:
- 1 failed payment
- 1 captured payment

Це узгоджується зі сценарієм повторної спроби оплати.

Під час розрахунку фінансових метрик необхідно
враховувати статус платіжної операції, оскільки
таблиця payments містить як успішні (captured),
так і невдалі (failed) платежі.

Для метрики підтверджених оплат враховуватимуться
лише записи зі статусом captured.

22 замовлення мають лише невдалу спробу оплати
без жодного підтвердженого платежу.

FINDING 03 — MISSING PAYMENT INFORMATION

230 замовлень (приблизно 0.26%) не мають
відповідних записів у payments.

Для аналітичних цілей вони поділені на дві групи:

GROUP 1 — CANCELLED / RETURNED

21 замовлення:
- 12 cancelled
- 9 returned

Це замовлення зі статусами скасування або повернення.

Відсутність платіжних записів не дозволяє
достовірно визначити їхній фінансовий результат.


GROUP 2 — UNCONFIRMED PAYMENT STATUS

209 замовлень:
- 175 delivered
- 22 shipped
- 12 processing

Фактичний стан оплати цих замовлень невідомий.

Дані не дозволяють встановити, чи були вони
оплачені, залишилися неоплаченими або
мають неповні платіжні записи.

Відсутні додаткові відомості, які дозволили б
достовірно відновити платіжну історію.

Це обмеження повноти даних, а не підтверджена
помилка у статусах замовлень.


FINDING 05 — ORDERS WITHOUT ORDER ITEMS

1 242 замовлення (1.38%) не мають записів у order_items.

Розподіл за статусами:
- 919 delivered
- 122 shipped
- 86 processing
- 60 cancelled
- 55 returned

1 240 із цих замовлень мають підтверджений
платіж зі статусом captured.

Серед 1 127 замовлень зі статусами delivered,
shipped та processing підтверджену оплату
мають 1 125 замовлень.

Відсутність товарних позицій унеможливлює
розрахунок вартості товарів та їх собівартості
на основі order_items.

Це обмеження повноти даних, яке може
впливати на точність окремих бізнес-метрик.


FINDING 06 — RETURNS DATA VALIDATION

Усі 12 000 записів returns мають відповідні
товарні позиції в order_items.

Нульових, від'ємних або NULL значень
у refund_amount не виявлено.

У всіх 12 000 записах refund_amount дорівнює
повній вартості товарної позиції без знижки.

У 1 849 випадках сума повернення перевищує
вартість товарної позиції після знижки.

Ці 1 849 випадків відповідають поверненням
товарних позицій із додатним discount_amount.

Це особливість розрахунку повернень у датасеті,
яка може впливати на фінансові метрики.

Без додаткових бізнес-правил неможливо
однозначно визначити, чи є це помилкою.


--------------------------------------------------------------------
ANALYTICAL DECISIONS
--------------------------------------------------------------------

1. Усі вихідні записи зберігаються без видалення.

2. Замовлення без записів у payments не враховуються
   в метриці підтверджених отриманих оплат.

3. Відсутність платіжного запису не інтерпретується
   автоматично як факт неоплати.

4. Групи Cancelled / Returned та
   Unconfirmed Payment Status зберігаються
   як окремі аналітичні категорії.

5. Ці замовлення не виключаються автоматично
   з усіх інших бізнес-метрик.

6. Правила розрахунку Revenue, Gross Sales,
   Net Revenue та інших показників будуть
   визначені на етапі Business Logic.

7. Обмеження датасету будуть задокументовані
   в README портфоліо-проєкту.

8. Замовлення без order_items залишаються
   в датасеті. Їх включення до аналітичних
   розрахунків визначатиметься окремо
   для кожної бізнес-метрики.
   
9. Під час розрахунку фінансових метрик
   враховуватиметься, що refund_amount
   не враховує знижку на товарну позицію.

10. JOIN Cardinality

    Перевірки не виявили повторних captured-платежів
    на рівні order_id та повторних записів returns
    на рівні order_item_id.

    Для поточної версії датасету ці зв'язки
    не створюють додаткового дублювання рядків.
    
STATUS:
Missing Payment Records — Analysis Completed.
Payment Status Validation — Completed.
Orders Without Order Items — Analysis Completed.
Returns Data Validation — Completed.
====================================================================
END OF SCRIPT
====================================================================
*/


































