-- =============================================================================
-- Sample Data สำหรับทดสอบระบบ POS เสน่ห์ข้าวมันไก่
-- รันหังจากการ setup database หลัก
-- =============================================================================

-- สร้างออเดอร์ตัวอย่างเพิ่มเติม
DO $$
DECLARE
    order_id_1 UUID := uuid_generate_v4();
    order_id_2 UUID := uuid_generate_v4();
    order_id_3 UUID := uuid_generate_v4();
    order_id_4 UUID := uuid_generate_v4();
    order_id_5 UUID := uuid_generate_v4();
BEGIN
    
    -- ออเดอร์ที่ 2: Takeaway
    INSERT INTO orders (
        id, queue_number, order_type, customer_name, customer_phone,
        items, subtotal, tax, total, status, created_by,
        created_at
    ) VALUES (
        order_id_2,
        'A002',
        'takeaway',
        'คุณสมชาย',
        '081-234-5678',
        '[
            {
                "sku": "A003",
                "name": "ข้าวมันไก่ทอด",
                "price": 60.00,
                "quantity": 1,
                "category": "rice",
                "station": "kitchen",
                "modifiers": [
                    {"id": "sauce-2", "name": "น้ำจิ้มเขียว", "price": 0}
                ]
            },
            {
                "sku": "C001", 
                "name": "น้ำเปล่า",
                "price": 10.00,
                "quantity": 1,
                "category": "drink",
                "station": "tea",
                "modifiers": []
            },
            {
                "sku": "D001",
                "name": "ไข่ลูกเขย", 
                "price": 15.00,
                "quantity": 1,
                "category": "side",
                "station": "kitchen",
                "modifiers": []
            }
        ]',
        85.00,
        5.95,
        90.95,
        'preparing',
        '550e8400-e29b-41d4-a716-446655440001',
        NOW() - INTERVAL '15 minutes'
    );
    
    -- สร้าง KDS tickets สำหรับออเดอร์ที่ 2
    INSERT INTO kds_tickets (
        order_id, queue_number, station, items,
        status, priority, order_type, started_at,
        created_at
    ) VALUES 
    (
        order_id_2,
        'A002',
        'kitchen',
        '[
            {
                "sku": "A003",
                "name": "ข้าวมันไก่ทอด",
                "price": 60.00,
                "quantity": 1,
                "modifiers": [{"id": "sauce-2", "name": "น้ำจิ้มเขียว", "price": 0}]
            },
            {
                "sku": "D001",
                "name": "ไข่ลูกเขย",
                "price": 15.00,
                "quantity": 1,
                "modifiers": []
            }
        ]',
        'in-progress',
        'normal',
        'takeaway',
        NOW() - INTERVAL '10 minutes',
        NOW() - INTERVAL '15 minutes'
    ),
    (
        order_id_2,
        'A002',
        'tea',
        '[
            {
                "sku": "C001",
                "name": "น้ำเปล่า",
                "price": 10.00,
                "quantity": 1,
                "modifiers": []
            }
        ]',
        'ready',
        'normal',
        'takeaway',
        NOW() - INTERVAL '15 minutes'
    );
    
    -- ออเดอร์ที่ 3: Delivery (Grab)
    INSERT INTO orders (
        id, queue_number, order_type, customer_name, customer_phone, platform,
        items, subtotal, tax, total, status, created_by,
        created_at
    ) VALUES (
        order_id_3,
        'A003',
        'delivery',
        'คุณสมหญิง',
        '082-345-6789',
        'Grab',
        '[
            {
                "sku": "A004",
                "name": "ข้าวมันไก่ผสม",
                "price": 65.00,
                "quantity": 2,
                "category": "rice",
                "station": "kitchen",
                "modifiers": [
                    {"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0}
                ]
            },
            {
                "sku": "B001",
                "name": "ชาเย็น", 
                "price": 30.00,
                "quantity": 2,
                "category": "tea",
                "station": "tea",
                "modifiers": [
                    {"id": "size-l", "name": "ใหญ่", "price": 5}
                ]
            }
        ]',
        160.00,
        11.20,
        171.20,
        'ready',
        '550e8400-e29b-41d4-a716-446655440001',
        NOW() - INTERVAL '25 minutes'
    );
    
    -- สร้าง KDS tickets สำหรับออเดอร์ที่ 3
    INSERT INTO kds_tickets (
        order_id, queue_number, station, items,
        status, priority, order_type, ready_at,
        created_at
    ) VALUES 
    (
        order_id_3,
        'A003',
        'kitchen',
        '[
            {
                "sku": "A004",
                "name": "ข้าวมันไก่ผสม",
                "price": 65.00,
                "quantity": 2,
                "modifiers": [{"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0}]
            }
        ]',
        'ready',
        'high',
        'delivery',
        NOW() - INTERVAL '5 minutes',
        NOW() - INTERVAL '25 minutes'
    ),
    (
        order_id_3,
        'A003',
        'tea',
        '[
            {
                "sku": "B001",
                "name": "ชาเย็น",
                "price": 30.00,
                "quantity": 2,
                "modifiers": [{"id": "size-l", "name": "ใหญ่", "price": 5}]
            }
        ]',
        'ready',
        'high',
        'delivery',
        NOW() - INTERVAL '5 minutes',
        NOW() - INTERVAL '25 minutes'
    );
    
    -- ออเดอร์ที่ 4: Dine-in (โต๊ะใหญ่)
    INSERT INTO orders (
        id, queue_number, order_type, table_number,
        items, subtotal, tax, total, status, created_by,
        created_at
    ) VALUES (
        order_id_4,
        'A004',
        'dine-in',
        'B3',
        '[
            {
                "sku": "A001",
                "name": "ข้าวมันไก่ธรรมดา",
                "price": 50.00,
                "quantity": 3,
                "category": "rice",
                "station": "kitchen",
                "modifiers": [
                    {"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0}
                ]
            },
            {
                "sku": "A002",
                "name": "ข้าวมันไก่ย่าง",
                "price": 55.00,
                "quantity": 1,
                "category": "rice", 
                "station": "kitchen",
                "modifiers": [
                    {"id": "sauce-2", "name": "น้ำจิ้มเขียว", "price": 0}
                ]
            },
            {
                "sku": "B001",
                "name": "ชาเย็น",
                "price": 25.00,
                "quantity": 2,
                "category": "tea",
                "station": "tea",
                "modifiers": []
            },
            {
                "sku": "B002",
                "name": "ชาร้อน",
                "price": 20.00,
                "quantity": 2,
                "category": "tea",
                "station": "tea", 
                "modifiers": []
            },
            {
                "sku": "D002",
                "name": "ตับไก่",
                "price": 20.00,
                "quantity": 2,
                "category": "side",
                "station": "kitchen",
                "modifiers": []
            }
        ]',
        285.00,
        19.95,
        304.95,
        'confirmed',
        '550e8400-e29b-41d4-a716-446655440001',
        NOW() - INTERVAL '5 minutes'
    );
    
    -- สร้าง KDS tickets สำหรับออเดอร์ที่ 4
    INSERT INTO kds_tickets (
        order_id, queue_number, station, items,
        status, priority, order_type, table_number,
        created_at
    ) VALUES 
    (
        order_id_4,
        'A004',
        'kitchen',
        '[
            {
                "sku": "A001",
                "name": "ข้าวมันไก่ธรรมดา",
                "price": 50.00,
                "quantity": 3,
                "modifiers": [{"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0}]
            },
            {
                "sku": "A002",
                "name": "ข้าวมันไก่ย่าง",
                "price": 55.00,
                "quantity": 1,
                "modifiers": [{"id": "sauce-2", "name": "น้ำจิ้มเขียว", "price": 0}]
            },
            {
                "sku": "D002",
                "name": "ตับไก่",
                "price": 20.00,
                "quantity": 2,
                "modifiers": []
            }
        ]',
        'new',
        'normal',
        'dine-in',
        'B3',
        NOW() - INTERVAL '5 minutes'
    ),
    (
        order_id_4,
        'A004', 
        'tea',
        '[
            {
                "sku": "B001",
                "name": "ชาเย็น",
                "price": 25.00,
                "quantity": 2,
                "modifiers": []
            },
            {
                "sku": "B002",
                "name": "ชาร้อน",
                "price": 20.00,
                "quantity": 2,
                "modifiers": []
            }
        ]',
        'new',
        'normal',
        'dine-in',
        'B3',
        NOW() - INTERVAL '5 minutes'
    );
    
    -- ออเดอร์ที่ 5: ออเดอร์เก่าที่ complete แล้ว (เมื่อเช้า)
    INSERT INTO orders (
        id, queue_number, order_type, table_number,
        items, subtotal, tax, total, status, created_by,
        created_at, completed_at
    ) VALUES (
        order_id_5,
        'A101',
        'dine-in',
        'A1',
        '[
            {
                "sku": "A001",
                "name": "ข้าวมันไก่ธรรมดา",
                "price": 50.00,
                "quantity": 1,
                "category": "rice",
                "station": "kitchen",
                "modifiers": []
            },
            {
                "sku": "C002",
                "name": "โค้ก",
                "price": 15.00,
                "quantity": 1,
                "category": "drink",
                "station": "tea",
                "modifiers": []
            }
        ]',
        65.00,
        4.55,
        69.55,
        'completed',
        '550e8400-e29b-41d4-a716-446655440001',
        NOW() - INTERVAL '3 hours',
        NOW() - INTERVAL '2 hours 50 minutes'
    );
    
    -- สร้าง KDS tickets สำหรับออเดอร์ที่ 5 (สถานะ closed)
    INSERT INTO kds_tickets (
        order_id, queue_number, station, items,
        status, priority, order_type, table_number,
        created_at, closed_at
    ) VALUES 
    (
        order_id_5,
        'A101',
        'kitchen',
        '[
            {
                "sku": "A001",
                "name": "ข้าวมันไก่ธรรมดา",
                "price": 50.00,
                "quantity": 1,
                "modifiers": []
            }
        ]',
        'closed',
        'normal',
        'dine-in',
        'A1',
        NOW() - INTERVAL '3 hours',
        NOW() - INTERVAL '2 hours 50 minutes'
    ),
    (
        order_id_5,
        'A101',
        'tea',
        '[
            {
                "sku": "C002",
                "name": "โค้ก",
                "price": 15.00,
                "quantity": 1,
                "modifiers": []
            }
        ]',
        'closed',
        'normal',
        'dine-in',
        'A1',
        NOW() - INTERVAL '3 hours',
        NOW() - INTERVAL '2 hours 50 minutes'
    );
    
    -- สร้างการชำระเงินสำหรับออเดอร์ที่ 5
    INSERT INTO payments (
        order_id, method, amount, paid_by, paid_at
    ) VALUES (
        order_id_5,
        'cash',
        69.55,
        '550e8400-e29b-41d4-a716-446655440001',
        NOW() - INTERVAL '2 hours 50 minutes'
    );
    
    -- เพิ่มการชำระเงินแบบ partial สำหรับออเดอร์ที่ 3
    INSERT INTO payments (
        order_id, method, amount, paid_by, paid_at
    ) VALUES (
        order_id_3,
        'transfer',
        100.00,
        '550e8400-e29b-41d4-a716-446655440001',
        NOW() - INTERVAL '20 minutes'
    );
    
END $$;

-- เพิ่มผู้ใช้เพิ่มเติม
INSERT INTO users (pin, role, name, permissions, is_active) VALUES
('4444', 'pos', 'พนักงานเก็บเงิน', ARRAY['pos', 'bills'], true),
('5555', 'kds', 'พ่อครัวหัวหน้า', ARRAY['kds'], true),
('6666', 'manager', 'ผู้จัดการร้าน', ARRAY['manager', 'reports', 'settings'], true)
ON CONFLICT (pin) DO NOTHING;

-- เพิ่มเมนูใหม่
INSERT INTO menu_items (sku, name, price, category, station, available, modifiers, preparation_time) VALUES
('A005', 'ข้าวมันไก่พิเศษ', 70.00, 'rice', 'kitchen', true, 
 '[
    {"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0, "category": "sauce"},
    {"id": "sauce-2", "name": "น้ำจิ้มเขียว", "price": 0, "category": "sauce"},
    {"id": "extra-1", "name": "ไข่ลูกเขย", "price": 10, "category": "extra"},
    {"id": "extra-2", "name": "ตับไก่", "price": 15, "category": "extra"}
 ]', 20),

('B003', 'ชาไทย', 30.00, 'tea', 'tea', true,
 '[
    {"id": "size-s", "name": "เล็ก", "price": 0, "category": "size"},
    {"id": "size-l", "name": "ใหญ่", "price": 5, "category": "size"}
 ]', 4),

('C003', 'สไปรท์', 15.00, 'drink', 'tea', true, '[]', 1),
('C004', 'น้ำส้ม', 20.00, 'drink', 'tea', true, '[]', 2),

('E001', 'ข้าวเปล่า', 15.00, 'side', 'kitchen', true, '[]', 3),
('E002', 'น้ำซุป', 10.00, 'side', 'kitchen', true, '[]', 2),

('F001', 'ไอศกรีมวานิลลา', 25.00, 'dessert', 'tea', true, '[]', 1),
('F002', 'ลูกชิ้นปิ้ง', 20.00, 'side', 'kitchen', false, '[]', 10)
ON CONFLICT (sku) DO NOTHING;

-- อัปเดต settings เพิ่มเติม
INSERT INTO settings (key, value, description) VALUES
(
  'menu_categories',
  '{
    "rice": {"name": "ข้าวมันไก่", "color": "#761F1C", "icon": "🍚"},
    "drink": {"name": "เครื่องดื่ม", "color": "#4ECDC4", "icon": "🥤"},
    "tea": {"name": "ชา", "color": "#FFE66D", "icon": "🧋"},
    "side": {"name": "เครื่องเคียง", "color": "#95A5A6", "icon": "🍳"},
    "dessert": {"name": "ของหวาน", "color": "#FF6B6B", "icon": "🍨"}
  }',
  'การตั้งค่าหมวดหมู่เมนู'
),
(
  'notification_settings',
  '{
    "new_order_sound": true,
    "ready_order_sound": true,
    "sla_warning_sound": true,
    "volume": 80,
    "vibration": true
  }',
  'การตั้งค่าแจ้งเตือน'
),
(
  'printer_settings',
  '{
    "kitchen_printer": {"enabled": true, "ip": "192.168.1.100", "port": 9100},
    "receipt_printer": {"enabled": true, "ip": "192.168.1.101", "port": 9100},
    "auto_print_kitchen": true,
    "auto_print_receipt": false
  }',
  'การตั้งค่าเครื่องพิมพ์'
)
ON CONFLICT (key) DO NOTHING;

-- คำนวณ daily summary อีกครั้ง
SELECT calculate_daily_summary();

-- แสดงสรุปข้อมูลที่เพิ่ม
SELECT 
    'สร้างข้อมูลตัวอย่างเสร็จสิ้น' as status,
    (SELECT COUNT(*) FROM orders WHERE DATE(created_at) = CURRENT_DATE) as orders_today,
    (SELECT COUNT(*) FROM kds_tickets WHERE DATE(created_at) = CURRENT_DATE) as tickets_today,
    (SELECT COUNT(*) FROM menu_items WHERE available = true) as available_menu_items;