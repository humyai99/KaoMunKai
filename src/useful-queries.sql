-- =============================================================================
-- Useful Queries สำหรับระบบ POS เสน่ห์ข้าวมันไก่
-- คำสั่ง SQL ที่มีประโยชน์สำหรับการจัดการและตรวจสอบข้อมูล
-- =============================================================================

-- =============================================================================
-- 1. DASHBOARD QUERIES - คำสั่งสำหรับ Dashboard
-- =============================================================================

-- สรุปยอดขายวันนี้
SELECT 
    COUNT(*) as total_orders,
    COUNT(CASE WHEN status = 'completed' THEN 1 END) as completed_orders,
    COUNT(CASE WHEN status IN ('confirmed', 'preparing', 'ready') THEN 1 END) as active_orders,
    COALESCE(SUM(CASE WHEN status = 'completed' THEN total END), 0) as total_revenue,
    COALESCE(AVG(CASE WHEN status = 'completed' THEN total END), 0) as avg_order_value
FROM orders 
WHERE DATE(created_at) = CURRENT_DATE;

-- TOP 5 เมนูขายดีวันนี้
SELECT 
    item_data->>'name' as menu_name,
    item_data->>'sku' as sku,
    SUM((item_data->>'quantity')::INTEGER) as total_quantity,
    SUM((item_data->>'price')::DECIMAL * (item_data->>'quantity')::INTEGER) as total_revenue,
    COUNT(DISTINCT o.id) as order_count
FROM orders o,
LATERAL jsonb_array_elements(items) as item_data
WHERE DATE(o.created_at) = CURRENT_DATE 
AND o.status = 'completed'
GROUP BY item_data->>'name', item_data->>'sku'
ORDER BY total_quantity DESC
LIMIT 5;

-- สถิติการชำระเงินวันนี้
SELECT 
    p.method,
    COUNT(*) as payment_count,
    SUM(p.amount) as total_amount,
    ROUND(AVG(p.amount), 2) as avg_amount
FROM payments p
JOIN orders o ON p.order_id = o.id
WHERE DATE(o.created_at) = CURRENT_DATE
GROUP BY p.method
ORDER BY total_amount DESC;

-- ประสิทธิภาพครัว (SLA Performance)
SELECT 
    station,
    COUNT(*) as total_tickets,
    COUNT(CASE WHEN sla_status = 'on_time' THEN 1 END) as on_time_count,
    COUNT(CASE WHEN sla_status = 'warning' THEN 1 END) as warning_count,
    COUNT(CASE WHEN sla_status = 'overdue' THEN 1 END) as overdue_count,
    ROUND(
        COUNT(CASE WHEN sla_status = 'on_time' THEN 1 END) * 100.0 / COUNT(*), 
        2
    ) as on_time_percentage
FROM kds_tickets_with_sla
WHERE DATE(created_at) = CURRENT_DATE
GROUP BY station;

-- =============================================================================
-- 2. KITCHEN DISPLAY QUERIES - คำสั่งสำหรับ KDS
-- =============================================================================

-- ตั๋วครัวที่ต้องทำ (เรียงตาม priority และเวลา)
SELECT 
    k.id,
    k.queue_number,
    k.order_type,
    k.table_number,
    k.items,
    k.status,
    k.priority,
    k.notes,
    EXTRACT(EPOCH FROM (NOW() - k.created_at))/60 as elapsed_minutes,
    k.sla_minutes,
    CASE 
        WHEN EXTRACT(EPOCH FROM (NOW() - k.created_at))/60 > k.sla_minutes THEN 'overdue'
        WHEN EXTRACT(EPOCH FROM (NOW() - k.created_at))/60 > (k.sla_minutes * 0.8) THEN 'warning'
        ELSE 'on_time'
    END as sla_status
FROM kds_tickets k
WHERE k.station = 'kitchen' 
AND k.status IN ('new', 'in-progress')
ORDER BY 
    CASE k.priority 
        WHEN 'urgent' THEN 1
        WHEN 'high' THEN 2 
        WHEN 'normal' THEN 3
    END,
    k.created_at ASC;

-- ตั๋วสถานีเครื่องดื่มที่ต้องทำ
SELECT 
    k.id,
    k.queue_number,
    k.order_type,
    k.table_number,
    k.items,
    k.status,
    k.priority,
    EXTRACT(EPOCH FROM (NOW() - k.created_at))/60 as elapsed_minutes,
    k.sla_minutes
FROM kds_tickets k
WHERE k.station = 'tea' 
AND k.status IN ('new', 'in-progress')
ORDER BY k.created_at ASC;

-- อัปเดตสถานะตั๋ว KDS
-- UPDATE kds_tickets 
-- SET status = 'in-progress', started_at = NOW()
-- WHERE id = 'ticket_id_here' AND status = 'new';

-- UPDATE kds_tickets 
-- SET status = 'ready', ready_at = NOW()
-- WHERE id = 'ticket_id_here' AND status = 'in-progress';

-- =============================================================================
-- 3. BILLS MANAGEMENT QUERIES - คำสั่งสำหรับจัดการบิล
-- =============================================================================

-- บิลที่ยังไม่ได้ชำระเงิน
SELECT 
    o.id,
    o.queue_number,
    o.order_type,
    o.table_number,
    o.customer_name,
    o.total,
    COALESCE(SUM(p.amount), 0) as paid_amount,
    (o.total - COALESCE(SUM(p.amount), 0)) as remaining_amount,
    o.created_at
FROM orders o
LEFT JOIN payments p ON o.id = p.order_id
WHERE o.status IN ('confirmed', 'preparing', 'ready', 'completed')
GROUP BY o.id, o.queue_number, o.order_type, o.table_number, o.customer_name, o.total, o.created_at
HAVING (o.total - COALESCE(SUM(p.amount), 0)) > 0
ORDER BY o.created_at ASC;

-- บิลที่ชำระเงินแล้ววันนี้
SELECT 
    o.id,
    o.queue_number,
    o.order_type,
    o.table_number,
    o.total,
    SUM(p.amount) as paid_amount,
    STRING_AGG(p.method, ', ') as payment_methods,
    o.completed_at
FROM orders o
JOIN payments p ON o.id = p.order_id
WHERE DATE(o.created_at) = CURRENT_DATE
AND o.total <= (SELECT SUM(amount) FROM payments WHERE order_id = o.id)
GROUP BY o.id, o.queue_number, o.order_type, o.table_number, o.total, o.completed_at
ORDER BY o.completed_at DESC;

-- เพิ่มการชำระเงิน
-- INSERT INTO payments (order_id, method, amount, paid_by)
-- VALUES ('order_id_here', 'cash', 100.00, 'user_id_here');

-- =============================================================================
-- 4. REPORTING QUERIES - คำสั่งสำหรับรายงาน
-- =============================================================================

-- รายงานยอดขายรายสัปดาห์
SELECT 
    DATE(created_at) as sale_date,
    COUNT(*) as total_orders,
    SUM(total) as total_revenue,
    SUM(tax) as total_tax,
    AVG(total) as avg_order_value
FROM orders 
WHERE created_at >= CURRENT_DATE - INTERVAL '7 days'
AND status = 'completed'
GROUP BY DATE(created_at)
ORDER BY sale_date DESC;

-- รายงานยอดขายรายเมนู (30 วันที่ผ่านมา)
SELECT 
    item_data->>'name' as menu_name,
    item_data->>'category' as category,
    SUM((item_data->>'quantity')::INTEGER) as total_quantity,
    SUM((item_data->>'price')::DECIMAL * (item_data->>'quantity')::INTEGER) as total_revenue,
    COUNT(DISTINCT o.id) as order_count,
    ROUND(AVG((item_data->>'price')::DECIMAL), 2) as avg_price
FROM orders o,
LATERAL jsonb_array_elements(items) as item_data
WHERE o.created_at >= CURRENT_DATE - INTERVAL '30 days'
AND o.status = 'completed'
GROUP BY item_data->>'name', item_data->>'category'
ORDER BY total_revenue DESC;

-- รายงานประสิทธิภาพตามชั่วโมง
SELECT 
    EXTRACT(HOUR FROM created_at) as hour_of_day,
    COUNT(*) as order_count,
    SUM(total) as total_revenue,
    AVG(
        EXTRACT(EPOCH FROM (completed_at - created_at))/60
    ) as avg_completion_time_minutes
FROM orders 
WHERE DATE(created_at) = CURRENT_DATE
AND status = 'completed'
AND completed_at IS NOT NULL
GROUP BY EXTRACT(HOUR FROM created_at)
ORDER BY hour_of_day;

-- รายงานลูกค้า (Top customers)
SELECT 
    customer_phone,
    customer_name,
    COUNT(*) as total_orders,
    SUM(total) as total_spent,
    AVG(total) as avg_order_value,
    MAX(created_at) as last_order_date
FROM orders 
WHERE customer_phone IS NOT NULL
AND created_at >= CURRENT_DATE - INTERVAL '90 days'
AND status = 'completed'
GROUP BY customer_phone, customer_name
HAVING COUNT(*) > 1
ORDER BY total_spent DESC
LIMIT 20;

-- =============================================================================
-- 5. INVENTORY & MENU QUERIES - คำสั่งสำหรับสินค้าและเมนู
-- =============================================================================

-- เมนูทั้งหมดแบ่งตามหมวดหมู่
SELECT 
    category,
    COUNT(*) as menu_count,
    COUNT(CASE WHEN available = true THEN 1 END) as available_count,
    AVG(price) as avg_price,
    MIN(price) as min_price,
    MAX(price) as max_price
FROM menu_items
GROUP BY category
ORDER BY category;

-- เมนูที่ขายไม่ออก (30 วันที่ผ่านมา)
SELECT 
    m.sku,
    m.name,
    m.category,
    m.price,
    m.available,
    COALESCE(sales.total_sold, 0) as total_sold_30_days
FROM menu_items m
LEFT JOIN (
    SELECT 
        item_data->>'sku' as sku,
        SUM((item_data->>'quantity')::INTEGER) as total_sold
    FROM orders o,
    LATERAL jsonb_array_elements(items) as item_data
    WHERE o.created_at >= CURRENT_DATE - INTERVAL '30 days'
    AND o.status = 'completed'
    GROUP BY item_data->>'sku'
) sales ON m.sku = sales.sku
WHERE COALESCE(sales.total_sold, 0) < 5
ORDER BY COALESCE(sales.total_sold, 0) ASC;

-- อัปเดตสถานะเมนู
-- UPDATE menu_items SET available = false WHERE sku = 'menu_sku_here';
-- UPDATE menu_items SET price = 55.00 WHERE sku = 'menu_sku_here';

-- =============================================================================
-- 6. USER & SYSTEM QUERIES - คำสั่งสำหรับผู้ใช้และระบบ
-- =============================================================================

-- กิจกรรมของผู้ใช้วันนี้
SELECT 
    u.name,
    u.role,
    COUNT(o.id) as orders_created,
    COUNT(p.id) as payments_processed,
    u.last_login
FROM users u
LEFT JOIN orders o ON u.id = o.created_by AND DATE(o.created_at) = CURRENT_DATE
LEFT JOIN payments p ON u.id = p.paid_by AND DATE(p.paid_at) = CURRENT_DATE
WHERE u.is_active = true
GROUP BY u.id, u.name, u.role, u.last_login
ORDER BY orders_created + payments_processed DESC;

-- การตั้งค่าระบบทั้งหมด
SELECT 
    key,
    value,
    description,
    updated_at
FROM settings
ORDER BY key;

-- อัปเดตการตั้งค่า
-- UPDATE settings 
-- SET value = '{"sla_minutes": 20, "auto_close_ready_tickets": true}'
-- WHERE key = 'kds_settings';

-- =============================================================================
-- 7. MAINTENANCE QUERIES - คำสั่งสำหรับบำรุงรักษา
-- =============================================================================

-- ทำความสะอาดข้อมูลเก่า (ออเดอร์เก่ากว่า 90 วัน)
-- DELETE FROM payments WHERE order_id IN (
--     SELECT id FROM orders WHERE created_at < CURRENT_DATE - INTERVAL '90 days'
-- );
-- DELETE FROM kds_tickets WHERE order_id IN (
--     SELECT id FROM orders WHERE created_at < CURRENT_DATE - INTERVAL '90 days'
-- );
-- DELETE FROM orders WHERE created_at < CURRENT_DATE - INTERVAL '90 days';

-- สำรองข้อมูลสำคัญ
SELECT 
    'users' as table_name, COUNT(*) as record_count FROM users
UNION ALL
SELECT 
    'menu_items', COUNT(*) FROM menu_items
UNION ALL  
SELECT 
    'orders', COUNT(*) FROM orders
UNION ALL
SELECT 
    'kds_tickets', COUNT(*) FROM kds_tickets
UNION ALL
SELECT 
    'payments', COUNT(*) FROM payments
UNION ALL
SELECT 
    'daily_summary', COUNT(*) FROM daily_summary;

-- ตรวจสอบ performance ของ database
SELECT 
    schemaname,
    tablename,
    attname,
    n_distinct,
    correlation
FROM pg_stats 
WHERE schemaname = 'public'
AND tablename IN ('orders', 'kds_tickets', 'menu_items', 'payments')
ORDER BY tablename, attname;

-- =============================================================================
-- 8. REALTIME TESTING QUERIES - คำสั่งทดสอบ Realtime
-- =============================================================================

-- สร้างออเดอร์ใหม่สำหรับทดสอบ realtime
-- INSERT INTO orders (
--     queue_number, order_type, table_number, items, 
--     subtotal, tax, total, status, created_by
-- ) VALUES (
--     generate_queue_number(),
--     'dine-in',
--     'TEST1',
--     '[{"sku": "A001", "name": "ข้าวมันไก่ธรรมดา", "price": 50.00, "quantity": 1, "category": "rice", "station": "kitchen", "modifiers": []}]',
--     50.00,
--     3.50,
--     53.50,
--     'confirmed',
--     '550e8400-e29b-41d4-a716-446655440001'
-- );

-- อัปเดตสถานะออเดอร์
-- UPDATE orders SET status = 'preparing' WHERE queue_number = 'A001';
-- UPDATE orders SET status = 'ready' WHERE queue_number = 'A001';
-- UPDATE orders SET status = 'completed', completed_at = NOW() WHERE queue_number = 'A001';

-- ทดสอบการอัปเดต KDS ticket
-- UPDATE kds_tickets SET status = 'in-progress', started_at = NOW() 
-- WHERE queue_number = 'A001' AND station = 'kitchen';

-- =============================================================================
-- 9. ANALYTICS QUERIES - คำสั่งสำหรับการวิเคราะห์
-- =============================================================================

-- แนวโน้มยอดขาย (เทียบสัปดาห์นี้กับสัปดาห์ที่แล้ว)
WITH this_week AS (
    SELECT SUM(total) as revenue
    FROM orders 
    WHERE created_at >= DATE_TRUNC('week', CURRENT_DATE)
    AND status = 'completed'
),
last_week AS (
    SELECT SUM(total) as revenue
    FROM orders 
    WHERE created_at >= DATE_TRUNC('week', CURRENT_DATE) - INTERVAL '7 days'
    AND created_at < DATE_TRUNC('week', CURRENT_DATE)
    AND status = 'completed'
)
SELECT 
    tw.revenue as this_week_revenue,
    lw.revenue as last_week_revenue,
    ROUND(
        ((tw.revenue - lw.revenue) / NULLIF(lw.revenue, 0)) * 100, 
        2
    ) as growth_percentage
FROM this_week tw, last_week lw;

-- ความนิยมของเมนูตามช่วงเวลา
SELECT 
    item_data->>'name' as menu_name,
    CASE 
        WHEN EXTRACT(HOUR FROM o.created_at) BETWEEN 6 AND 10 THEN 'เช้า'
        WHEN EXTRACT(HOUR FROM o.created_at) BETWEEN 11 AND 14 THEN 'เที่ยง'
        WHEN EXTRACT(HOUR FROM o.created_at) BETWEEN 15 AND 17 THEN 'บ่าย'
        ELSE 'เย็น'
    END as time_period,
    SUM((item_data->>'quantity')::INTEGER) as total_quantity
FROM orders o,
LATERAL jsonb_array_elements(items) as item_data
WHERE DATE(o.created_at) = CURRENT_DATE
AND o.status = 'completed'
GROUP BY item_data->>'name', 
    CASE 
        WHEN EXTRACT(HOUR FROM o.created_at) BETWEEN 6 AND 10 THEN 'เช้า'
        WHEN EXTRACT(HOUR FROM o.created_at) BETWEEN 11 AND 14 THEN 'เที่ยง'
        WHEN EXTRACT(HOUR FROM o.created_at) BETWEEN 15 AND 17 THEN 'บ่าย'
        ELSE 'เย็น'
    END
ORDER BY menu_name, time_period;

-- คำนวณ daily summary สำหรับวันที่ต้องการ
-- SELECT calculate_daily_summary('2024-01-15');

-- =============================================================================
-- 10. TROUBLESHOOTING QUERIES - คำสั่งแก้ไขปัญหา
-- =============================================================================

-- ตรวจสอบ Functions ที่มีปัญหา
SELECT 
    proname as function_name,
    proargnames as arguments,
    prosrc as function_body
FROM pg_proc 
WHERE proname LIKE '%calculate%' OR proname LIKE '%daily%';

-- ตรวจสอบ Indexes
SELECT 
    tablename,
    indexname,
    indexdef
FROM pg_indexes 
WHERE schemaname = 'public'
ORDER BY tablename, indexname;

-- ตรวจสอบ RLS Policies
SELECT 
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual
FROM pg_policies 
WHERE schemaname = 'public'
ORDER BY tablename, policyname;

-- ตรวจสอบ Realtime Publication
SELECT 
    pubname,
    schemaname,
    tablename
FROM pg_publication_tables 
WHERE pubname = 'supabase_realtime'
ORDER BY tablename;

-- ตรวจสอบสถานะตาราง
SELECT 
    schemaname,
    tablename,
    hasindexes,
    hasrules,
    hastriggers,
    rowsecurity
FROM pg_tables 
WHERE schemaname = 'public'
ORDER BY tablename;

-- ทดสอบ Daily Summary Function (ใช้เมื่อแก้ไขปัญหาแล้ว)
-- SELECT calculate_daily_summary();

-- ตรวจสอบข้อมูล Daily Summary
SELECT 
    date,
    total_orders,
    total_revenue,
    payment_methods,
    array_length(top_items::jsonb, 1) as top_items_count,
    average_order_time
FROM daily_summary 
ORDER BY date DESC
LIMIT 7;

-- แสดงข้อมูล Connection
SELECT 
    pid,
    usename,
    application_name,
    client_addr,
    backend_start,
    state,
    query
FROM pg_stat_activity 
WHERE state = 'active'
AND pid != pg_backend_pid(); -- ไม่แสดง query ปัจจุบัน

-- ตรวจสอบการใช้งาน Memory และ Performance
SELECT 
    query,
    calls,
    total_time,
    mean_time,
    rows
FROM pg_stat_statements 
WHERE query LIKE '%orders%' OR query LIKE '%kds_tickets%' OR query LIKE '%payments%'
ORDER BY total_time DESC
LIMIT 10;

-- ตรวจสอบ Table Stats
SELECT 
    schemaname,
    tablename,
    n_tup_ins as inserts,
    n_tup_upd as updates,
    n_tup_del as deletes,
    n_live_tup as live_rows,
    n_dead_tup as dead_rows
FROM pg_stat_user_tables 
WHERE schemaname = 'public'
ORDER BY tablename;

-- =============================================================================
-- สิ้นสุดไฟล์ Useful Queries
-- =============================================================================