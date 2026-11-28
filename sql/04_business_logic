
/*
============================================================
E-COMMERCE CUSTOMER & REVENUE ANALYSIS
04. BUSINESS LOGIC
============================================================

Мета:
Визначити правила розрахунку фінансових показників
та перевірити узгодженість даних про замовлення,
платежі й повернення.

Період даних: 2023–2025
============================================================
*/


-- ==========================================================
-- 1. ORDER VALUE VS CAPTURED PAYMENTS
-- ==========================================================

-- Мета:
-- Порівняти вартість товарів після знижок із сумою
-- підтверджених платежів на рівні замовлення.

WITH order_totals AS (
    SELECT
        oi.order_id,
        SUM(
            oi.quantity * oi.unit_price - oi.discount_amount
        ) AS order_value
    FROM order_items oi
    GROUP BY oi.order_id
),
payment_totals AS (
    SELECT
        order_id,
        SUM(amount) AS captured_amount
    FROM payments
    WHERE status = 'captured'
    GROUP BY order_id
)
SELECT
    o.order_id,
    o.order_value,
    p.captured_amount,
    o.order_value - p.captured_amount AS diff
FROM order_totals o
INNER JOIN payment_totals p
    ON o.order_id = p.order_id
WHERE o.order_value - p.captured_amount != 0;

-- Result:
-- Запит не повернув жодного рядка.

-- Висновок:
-- Для замовлень із товарними позиціями та підтвердженими
-- платежами розбіжностей між розрахованою вартістю
-- товарів і сумою платежів не виявлено.


-- ==========================================================
-- 2. REFUND AMOUNT BY ORDER
-- ==========================================================

-- Мета:
-- Розрахувати загальну суму повернень для кожного
-- замовлення через зв'язок returns та order_items.

SELECT
    oi.order_id,
    SUM(r.refund_amount) AS total_refund
FROM order_items oi
INNER JOIN "returns" r
    ON oi.order_item_id = r.order_item_id
GROUP BY oi.order_id;

-- Result:
-- 11 245 замовлень із поверненнями.
-- Загалом у returns міститься 12 000 записів.

-- Висновок:
-- Одне замовлення може містити декілька повернень.
-- Для фінансового аналізу суми повернень потрібно
-- агрегувати на рівні order_id.


-- ==========================================================
-- 3. NET REVENUE CALCULATION
-- ==========================================================

-- Мета:
-- Розрахувати Net Revenue для замовлень із
-- підтвердженими платежами з урахуванням повернень.

WITH payment_totals AS (
    SELECT
        order_id,
        SUM(amount) AS captured_amount
    FROM payments
    WHERE status = 'captured'
    GROUP BY order_id
),
refund_totals AS (
    SELECT
        oi.order_id,
        SUM(r.refund_amount) AS total_refund
    FROM order_items oi
    INNER JOIN "returns" r
        ON oi.order_item_id = r.order_item_id
    GROUP BY oi.order_id
)
SELECT
    p.order_id,
    p.captured_amount,
    COALESCE(r.total_refund, 0) AS total_refund,
    p.captured_amount - COALESCE(r.total_refund, 0)
        AS net_revenue
FROM payment_totals p
LEFT JOIN refund_totals r
    ON p.order_id = r.order_id
ORDER BY net_revenue ASC;

-- Result:
-- Виявлено замовлення з від'ємним Net Revenue.
-- Приклад: order_id = 16240
-- captured_amount = 331.66
-- total_refund = 354.66
-- net_revenue = -23.00

-- Висновок:
-- В окремих замовленнях сума повернень перевищує
-- суму підтверджених платежів.
-- Це узгоджується з особливістю датасету:
-- refund_amount розраховується без урахування знижок.


/*
============================================================
4. BUSINESS LOGIC FINDINGS & ANALYTICAL DECISIONS
============================================================

FINDING 01 — PAYMENT RECONCILIATION

Для замовлень із товарними позиціями та підтвердженими
платежами суми order_value і captured_amount збігаються.

Цей висновок не поширюється на замовлення без товарних
позицій або без підтверджених платежів.


FINDING 02 — REFUND AGGREGATION

12 000 записів про повернення відповідають
11 245 унікальним замовленням.

Для коректного розрахунку повернення агрегуються
на рівні order_id перед об'єднанням із платежами.


FINDING 03 — NEGATIVE NET REVENUE

Виявлено замовлення з від'ємним Net Revenue.

Причина узгоджується з раніше встановленою
особливістю даних: суми повернень можуть
перевищувати вартість товарів після знижок.

Від'ємні значення зберігаються без коригування.


ANALYTICAL DECISIONS

01. Captured Amount
    Враховуються лише платежі зі статусом 'captured'.

02. Refunds
    Використовується фактичне значення refund_amount.

03. Net Revenue
    net_revenue = captured_amount - total_refund.

04. Missing Refunds
    Для замовлень без повернень total_refund = 0.

05. Negative Net Revenue
    Від'ємні значення зберігаються.

06. Missing Payments
    Відсутність підтвердженого платежу не є
    автоматичним доказом неоплаченого замовлення.

07. Data Limitations
    Поточний розрахунок Net Revenue охоплює
    замовлення з підтвердженими платежами.
    У фінальному датасеті інші замовлення
    зберігатимуться, а правила їх врахування
    залежатимуть від конкретної метрики.

08. Revenue Recognition
    Показник Net Revenue використовується
    як аналітична модель на основі підтверджених
    платежів і повернень, а не як підтверджений
    бухгалтерський дохід.


STATUS: BUSINESS LOGIC VALIDATION COMPLETED

NEXT STEP:
05_final_analysis.sql — підготовка фінального
аналітичного датасету для Tableau.

============================================================
END OF SCRIPT
============================================================
*/
