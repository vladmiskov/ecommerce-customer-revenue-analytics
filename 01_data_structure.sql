/*
====================================================================
PROJECT: E-Commerce Customer & Revenue Analysis
DATABASE: ecommerce_analysis
FILE: 01_data_structure.sql

DESCRIPTION:
Огляд структури вихідних таблиць, їхньої деталізації,
ключів і зв'язків перед перевіркою якості даних.

DATA PERIOD: 2023-01-01 — 2025-12-31
DATA SOURCE: Synthetic E-Commerce Dataset

TABLES:
  orders, order_items, customers, products, categories,
  payments, returns

IMPORTANT:
Цей скрипт лише читає метадані й дані; не змінює таблиці.
Перелік колонок, типи, обмеження та фактичні ключі
перевіряються запитами нижче, а не припускаються.
====================================================================
*/

-- ==================================================================
-- 1. TABLE INVENTORY
-- ==================================================================
-- Мета: перевірити кількість рядків у семи вихідних таблицях.
-- Раніше зафіксовано:
-- orders: 90 000; order_items: 215 000; customers: 12 000;
-- categories: 24; payments: 95 000; returns: 12 000.
-- Кількість products перевіряємо повторно за фактичними даними.

SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'categories', COUNT(*) FROM categories
UNION ALL SELECT 'payments', COUNT(*) FROM payments
UNION ALL SELECT 'returns', COUNT(*) FROM "returns"
ORDER BY table_name;

-- ==================================================================
-- 2. COLUMN STRUCTURE
-- ==================================================================
-- Мета: отримати реальні назви полів, типи та NULL-обмеження.

SELECT table_name,
       ordinal_position,
       column_name,
       data_type,
       is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'orders', 'order_items', 'customers', 'products',
      'categories', 'payments', 'returns'
  )
ORDER BY table_name, ordinal_position;

-- ==================================================================
-- 3. PRIMARY AND FOREIGN KEY CONSTRAINTS
-- ==================================================================
-- Мета: перевірити фактично оголошені PK/FK.
-- Відсутність FK-обмеження в схемі не означає, що зв'язку
-- між полями немає: цілісність перевіряємо в 02_data_quality.sql.

SELECT tc.table_name,
       tc.constraint_type,
       tc.constraint_name,
       kcu.column_name,
       ccu.table_name AS referenced_table,
       ccu.column_name AS referenced_column
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
 AND tc.table_schema = kcu.table_schema
LEFT JOIN information_schema.constraint_column_usage ccu
  ON tc.constraint_name = ccu.constraint_name
 AND tc.table_schema = ccu.table_schema
WHERE tc.table_schema = 'public'
  AND tc.table_name IN (
      'orders', 'order_items', 'customers', 'products',
      'categories', 'payments', 'returns'
  )
  AND tc.constraint_type IN ('PRIMARY KEY', 'FOREIGN KEY')
ORDER BY tc.table_name, tc.constraint_type, tc.constraint_name;

-- ==================================================================
-- 4. RELATIONSHIPS AND DATA GRAIN
-- ==================================================================
/*
Робочі зв'язки, використані у фінальному датасеті:

customers.customer_id      -> orders.customer_id
orders.order_id            -> order_items.order_id
orders.order_id            -> payments.order_id
order_items.order_item_id  -> returns.order_item_id
products.product_id        -> order_items.product_id
categories.category_id     -> products.category_id

Важливо для аналітики:
- orders: рівень замовлення (order_id).
- order_items: рівень товарної позиції (order_item_id).
- payments: рівень платіжного запису (payment_id);
  в одного замовлення може бути кілька платежів.
- returns: рівень запису про повернення (return_id),
  прив'язаного до товарної позиції.
- customers: рівень клієнта (customer_id).
- products: рівень товару (product_id).
- categories: рівень категорії (category_id).

Ці зв'язки описують логіку JOIN. Фактичні PK/FK та
унікальність полів підтверджуються результатами запитів.
*/

-- ==================================================================
-- 5. TIME COVERAGE
-- ==================================================================
-- Мета: перевірити діапазон дат замовлень.

SELECT MIN(ordered_at) AS first_order_at,
       MAX(ordered_at) AS last_order_at,
       COUNT(*) AS order_count
FROM orders;

-- ==================================================================
-- 6. ANALYTICAL NOTES / HANDOFF
-- ==================================================================
/*
1. Під час JOIN orders -> order_items кількість рядків може
   збільшуватися: це не обов'язково дублювання замовлень.
2. Payments містить як captured, так і failed операції;
   статус потрібно враховувати у фінансових метриках.
3. Замовлення без order_items або без payments не видаляються
   автоматично; їхній вплив оцінюється в 02_data_quality.sql.
4. Правила розрахунку revenue/refunds описані окремо
   в 04_business_logic.sql.
5. Фінальна структура для Tableau — 05_final_dataset.sql.

STATUS: STRUCTURE DOCUMENTATION PREPARED.
Наступний крок: виконати запити та зберегти їхні результати
для підтвердження фактичних типів, ключів і кількості рядків.
====================================================================
END OF SCRIPT
====================================================================
*/
