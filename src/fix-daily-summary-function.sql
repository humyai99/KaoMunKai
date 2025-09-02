-- =============================================================================
-- Fix for calculate_daily_summary function
-- แก้ไข Error: aggregate function calls cannot be nested
-- =============================================================================

-- Drop และสร้าง function ใหม่
DROP FUNCTION IF EXISTS calculate_daily_summary(DATE);

-- Function to calculate daily summary (แก้ไขแล้ว)
CREATE OR REPLACE FUNCTION calculate_daily_summary(target_date DATE DEFAULT CURRENT_DATE)
RETURNS VOID AS $
DECLARE
    total_orders_count INTEGER;
    total_revenue_amount DECIMAL(10,2);
    total_tax_amount DECIMAL(10,2);
    payment_methods_data JSONB;
    top_items_data JSONB;
    avg_order_time_seconds INTEGER;
BEGIN
    -- คำนวณยอดรวม
    SELECT 
        COUNT(*),
        COALESCE(SUM(total), 0),
        COALESCE(SUM(tax), 0)
    INTO 
        total_orders_count,
        total_revenue_amount, 
        total_tax_amount
    FROM orders 
    WHERE DATE(created_at) = target_date 
    AND status = 'completed';
    
    -- คำนวณ payment methods using CTE (แก้ไขจาก nested aggregates)
    WITH payment_summary AS (
        SELECT 
            p.method,
            COUNT(*) as payment_count,
            SUM(p.amount) as payment_amount
        FROM payments p
        JOIN orders o ON p.order_id = o.id
        WHERE DATE(o.created_at) = target_date
        GROUP BY p.method
    )
    SELECT COALESCE(
        jsonb_object_agg(
            method, 
            jsonb_build_object(
                'count', payment_count,
                'amount', payment_amount
            )
        ), 
        '{}'::jsonb
    )
    INTO payment_methods_data
    FROM payment_summary;
    
    -- คำนวณ top items using CTE (แก้ไขจาก nested aggregates)
    WITH top_items_calc AS (
        SELECT 
            item_data->>'name' as item_name,
            SUM((item_data->>'quantity')::INTEGER) as total_quantity,
            SUM((item_data->>'price')::DECIMAL * (item_data->>'quantity')::INTEGER) as total_revenue
        FROM orders,
        LATERAL jsonb_array_elements(items) as item_data
        WHERE DATE(created_at) = target_date 
        AND status = 'completed'
        GROUP BY item_data->>'name'
        ORDER BY total_quantity DESC
        LIMIT 10
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'name', item_name,
                'quantity', total_quantity,
                'revenue', total_revenue
            )
        ), 
        '[]'::jsonb
    )
    INTO top_items_data
    FROM top_items_calc;
    
    -- คำนวณเวลาเฉลี่ยต่อออเดอร์ (จาก created_at ถึง completed_at)
    SELECT COALESCE(
        AVG(EXTRACT(EPOCH FROM (completed_at - created_at))), 
        0
    )::INTEGER
    INTO avg_order_time_seconds
    FROM orders 
    WHERE DATE(created_at) = target_date 
    AND status = 'completed' 
    AND completed_at IS NOT NULL;
    
    -- Insert หรือ Update daily summary
    INSERT INTO daily_summary (
        date, 
        total_orders, 
        total_revenue, 
        total_tax,
        payment_methods, 
        top_items, 
        average_order_time,
        updated_at
    )
    VALUES (
        target_date,
        total_orders_count,
        total_revenue_amount,
        total_tax_amount, 
        payment_methods_data,
        top_items_data,
        avg_order_time_seconds,
        NOW()
    )
    ON CONFLICT (date) 
    DO UPDATE SET
        total_orders = EXCLUDED.total_orders,
        total_revenue = EXCLUDED.total_revenue,
        total_tax = EXCLUDED.total_tax,
        payment_methods = EXCLUDED.payment_methods,
        top_items = EXCLUDED.top_items,
        average_order_time = EXCLUDED.average_order_time,
        updated_at = NOW();
END;
$$ LANGUAGE plpgsql;

-- ทดสอบ function
SELECT calculate_daily_summary();

-- ตรวจสอบผลลัพธ์
SELECT 
    date,
    total_orders,
    total_revenue,
    payment_methods,
    top_items,
    average_order_time
FROM daily_summary 
WHERE date = CURRENT_DATE;

-- แสดงผลการแก้ไข
SELECT '✅ Function calculate_daily_summary ได้รับการแก้ไขแล้ว - ไม่มี nested aggregate functions' as status;