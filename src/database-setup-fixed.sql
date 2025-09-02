-- =============================================================================
-- เสน่ห์ข้าวมันไก่ POS Database Setup (แก้ไข Syntax Error แล้ว)
-- สำหรับ Supabase PostgreSQL
-- =============================================================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =============================================================================
-- 1. USERS TABLE - ผู้ใช้งานระบบ
-- =============================================================================
CREATE TABLE IF NOT EXISTS users (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  pin TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('pos', 'kds', 'manager', 'admin')),
  name TEXT NOT NULL,
  permissions TEXT[] NOT NULL DEFAULT '{}',
  last_login TIMESTAMP WITH TIME ZONE,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =============================================================================
-- 2. CATEGORIES TABLE - หมวดหมู่เมนู
-- =============================================================================
CREATE TABLE IF NOT EXISTS categories (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  name TEXT NOT NULL,
  name_en TEXT,
  order_index INTEGER NOT NULL DEFAULT 0,
  color TEXT DEFAULT '#761F1C',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =============================================================================
-- 3. MENU_ITEMS TABLE - รายการเมนู
-- =============================================================================
CREATE TABLE IF NOT EXISTS menu_items (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  sku TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  name_en TEXT,
  price DECIMAL(10,2) NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('rice', 'drink', 'tea', 'side', 'dessert')),
  station TEXT NOT NULL CHECK (station IN ('kitchen', 'tea', 'all')),
  image_url TEXT,
  image_alt TEXT,
  available BOOLEAN DEFAULT TRUE,
  description TEXT,
  modifiers JSONB DEFAULT '[]',
  preparation_time INTEGER DEFAULT 10, -- นาที
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =============================================================================
-- 4. ORDERS TABLE - ออเดอร์
-- =============================================================================
CREATE TABLE IF NOT EXISTS orders (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  queue_number TEXT NOT NULL,
  order_type TEXT NOT NULL CHECK (order_type IN ('dine-in', 'takeaway', 'delivery')),
  table_number TEXT,
  customer_name TEXT,
  customer_phone TEXT,
  platform TEXT, -- สำหรับ delivery platforms
  items JSONB NOT NULL DEFAULT '[]',
  subtotal DECIMAL(10,2) NOT NULL DEFAULT 0,
  tax DECIMAL(10,2) NOT NULL DEFAULT 0,
  total DECIMAL(10,2) NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'draft' 
    CHECK (status IN ('draft', 'pending', 'confirmed', 'preparing', 'ready', 'completed', 'cancelled')),
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  completed_at TIMESTAMP WITH TIME ZONE
);

-- =============================================================================
-- 5. PAYMENTS TABLE - การชำระเงิน
-- =============================================================================
CREATE TABLE IF NOT EXISTS payments (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  method TEXT NOT NULL CHECK (method IN ('cash', 'qr', 'card', 'transfer')),
  amount DECIMAL(10,2) NOT NULL,
  change_amount DECIMAL(10,2) DEFAULT 0,
  reference TEXT, -- หมายเลขอ้างอิง เช่น slip number
  paid_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  paid_by UUID REFERENCES users(id),
  notes TEXT
);

-- =============================================================================
-- 6. KDS_TICKETS TABLE - ตั้งครัว/เครื่องดื่ม
-- =============================================================================
CREATE TABLE IF NOT EXISTS kds_tickets (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  queue_number TEXT NOT NULL,
  station TEXT NOT NULL CHECK (station IN ('kitchen', 'tea')),
  items JSONB NOT NULL DEFAULT '[]',
  status TEXT NOT NULL DEFAULT 'new' 
    CHECK (status IN ('new', 'in-progress', 'ready', 'closed')),
  priority TEXT NOT NULL DEFAULT 'normal' 
    CHECK (priority IN ('normal', 'high', 'urgent')),
  sla_minutes INTEGER DEFAULT 15,
  estimated_time INTEGER, -- นาทีที่คาดว่าจะเสร็จ
  notes TEXT,
  order_type TEXT NOT NULL,
  table_number TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  started_at TIMESTAMP WITH TIME ZONE,
  ready_at TIMESTAMP WITH TIME ZONE,
  closed_at TIMESTAMP WITH TIME ZONE
);

-- =============================================================================
-- 7. SETTINGS TABLE - การตั้งค่าระบบ
-- =============================================================================
CREATE TABLE IF NOT EXISTS settings (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  key TEXT NOT NULL UNIQUE,
  value JSONB NOT NULL,
  description TEXT,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_by UUID REFERENCES users(id)
);

-- =============================================================================
-- 8. DAILY_SUMMARY TABLE - สรุปยอดขายรายวัน
-- =============================================================================
CREATE TABLE IF NOT EXISTS daily_summary (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  date DATE NOT NULL UNIQUE,
  total_orders INTEGER DEFAULT 0,
  total_revenue DECIMAL(10,2) DEFAULT 0,
  total_tax DECIMAL(10,2) DEFAULT 0,
  payment_methods JSONB DEFAULT '{}',
  top_items JSONB DEFAULT '[]',
  average_order_time INTEGER, -- วินาที
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =============================================================================
-- 9. CREATE INDEXES - สร้าง Index เพื่อความเร็ว
-- =============================================================================

-- Orders indexes
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_created_at ON orders(created_at);
CREATE INDEX IF NOT EXISTS idx_orders_queue_number ON orders(queue_number);
CREATE INDEX IF NOT EXISTS idx_orders_order_type ON orders(order_type);

-- KDS Tickets indexes  
CREATE INDEX IF NOT EXISTS idx_kds_tickets_station ON kds_tickets(station);
CREATE INDEX IF NOT EXISTS idx_kds_tickets_status ON kds_tickets(status);
CREATE INDEX IF NOT EXISTS idx_kds_tickets_created_at ON kds_tickets(created_at);
CREATE INDEX IF NOT EXISTS idx_kds_tickets_order_id ON kds_tickets(order_id);

-- Menu items indexes
CREATE INDEX IF NOT EXISTS idx_menu_items_category ON menu_items(category);
CREATE INDEX IF NOT EXISTS idx_menu_items_station ON menu_items(station);
CREATE INDEX IF NOT EXISTS idx_menu_items_available ON menu_items(available);

-- Payments indexes
CREATE INDEX IF NOT EXISTS idx_payments_order_id ON payments(order_id);
CREATE INDEX IF NOT EXISTS idx_payments_paid_at ON payments(paid_at);
CREATE INDEX IF NOT EXISTS idx_payments_method ON payments(method);

-- Users indexes
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);
CREATE INDEX IF NOT EXISTS idx_users_is_active ON users(is_active);

-- =============================================================================
-- 10. CREATE FUNCTIONS - สร้างฟังก์ชันช่วย
-- =============================================================================

-- Function to generate queue number
CREATE OR REPLACE FUNCTION generate_queue_number()
RETURNS TEXT AS $$
DECLARE
    today_date DATE := CURRENT_DATE;
    order_count INTEGER;
    queue_num TEXT;
BEGIN
    SELECT COUNT(*) INTO order_count
    FROM orders 
    WHERE DATE(created_at) = today_date;
    
    queue_num := 'A' || LPAD((order_count + 1)::TEXT, 3, '0');
    RETURN queue_num;
END;
$$ LANGUAGE plpgsql;

-- Function to update order status and related KDS tickets
CREATE OR REPLACE FUNCTION update_order_with_kds()
RETURNS TRIGGER AS $$
BEGIN
    -- เมื่อออเดอร์ถูก complete ให้ปิด KDS tickets ทั้งหมด
    IF NEW.status = 'completed' AND OLD.status != 'completed' THEN
        UPDATE kds_tickets 
        SET status = 'closed', closed_at = NOW()
        WHERE order_id = NEW.id AND status != 'closed';
    END IF;
    
    -- อัปเดต updated_at
    NEW.updated_at = NOW();
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function to calculate daily summary (แก้ไข syntax error)
CREATE OR REPLACE FUNCTION calculate_daily_summary(target_date DATE DEFAULT CURRENT_DATE)
RETURNS VOID AS $$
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

-- =============================================================================
-- 11. CREATE TRIGGERS - สร้าง Triggers
-- =============================================================================

-- Trigger สำหรับอัปเดต updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply triggers
DROP TRIGGER IF EXISTS update_users_updated_at ON users;
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_categories_updated_at ON categories;
CREATE TRIGGER update_categories_updated_at
    BEFORE UPDATE ON categories
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_menu_items_updated_at ON menu_items;
CREATE TRIGGER update_menu_items_updated_at
    BEFORE UPDATE ON menu_items
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_settings_updated_at ON settings;
CREATE TRIGGER update_settings_updated_at
    BEFORE UPDATE ON settings
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Trigger สำหรับ orders
DROP TRIGGER IF EXISTS update_order_trigger ON orders;
CREATE TRIGGER update_order_trigger
    BEFORE UPDATE ON orders
    FOR EACH ROW
    EXECUTE FUNCTION update_order_with_kds();

-- =============================================================================
-- 12. ROW LEVEL SECURITY (RLS) - ความปลอดภัย
-- =============================================================================

-- Enable RLS for all tables
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE menu_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE kds_tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_summary ENABLE ROW LEVEL SECURITY;

-- Create policies (สำหรับ demo อนุญาตทุกคนเข้าถึงได้)
-- ในการใช้งานจริงควรจำกัดสิทธิ์ตาม role

CREATE POLICY "Enable all operations for all users" ON users FOR ALL USING (true);
CREATE POLICY "Enable all operations for all users" ON categories FOR ALL USING (true);
CREATE POLICY "Enable all operations for all users" ON menu_items FOR ALL USING (true);
CREATE POLICY "Enable all operations for all users" ON orders FOR ALL USING (true);
CREATE POLICY "Enable all operations for all users" ON payments FOR ALL USING (true);
CREATE POLICY "Enable all operations for all users" ON kds_tickets FOR ALL USING (true);
CREATE POLICY "Enable all operations for all users" ON settings FOR ALL USING (true);
CREATE POLICY "Enable all operations for all users" ON daily_summary FOR ALL USING (true);

-- =============================================================================
-- 13. ENABLE REALTIME - เปิดใช้งาน Realtime
-- =============================================================================

-- Enable realtime for important tables
ALTER PUBLICATION supabase_realtime ADD TABLE orders;
ALTER PUBLICATION supabase_realtime ADD TABLE kds_tickets;
ALTER PUBLICATION supabase_realtime ADD TABLE menu_items;
ALTER PUBLICATION supabase_realtime ADD TABLE categories;
ALTER PUBLICATION supabase_realtime ADD TABLE payments;

-- =============================================================================
-- 14. CREATE VIEWS - สร้าง Views สำหรับ reporting
-- =============================================================================

-- View สำหรับ orders พร้อม payment status
CREATE OR REPLACE VIEW orders_with_payment AS
SELECT 
    o.*,
    COALESCE(SUM(p.amount), 0) as paid_amount,
    (o.total - COALESCE(SUM(p.amount), 0)) as remaining_amount,
    CASE 
        WHEN COALESCE(SUM(p.amount), 0) >= o.total THEN 'paid'
        WHEN COALESCE(SUM(p.amount), 0) > 0 THEN 'partial'
        ELSE 'unpaid'
    END as payment_status
FROM orders o
LEFT JOIN payments p ON o.id = p.order_id
GROUP BY o.id;

-- View สำหรับ KDS tickets พร้อมเวลา SLA
CREATE OR REPLACE VIEW kds_tickets_with_sla AS
SELECT 
    k.*,
    EXTRACT(EPOCH FROM (NOW() - k.created_at))/60 as elapsed_minutes,
    CASE 
        WHEN k.status = 'closed' THEN 'completed'
        WHEN EXTRACT(EPOCH FROM (NOW() - k.created_at))/60 > k.sla_minutes THEN 'overdue'
        WHEN EXTRACT(EPOCH FROM (NOW() - k.created_at))/60 > (k.sla_minutes * 0.8) THEN 'warning'
        ELSE 'on_time'
    END as sla_status
FROM kds_tickets k;

-- View สำหรับ popular items
CREATE OR REPLACE VIEW popular_items AS
SELECT 
    item_data->>'sku' as sku,
    item_data->>'name' as name,
    item_data->>'category' as category,
    COUNT(*) as order_count,
    SUM((item_data->>'quantity')::INTEGER) as total_quantity,
    SUM((item_data->>'price')::DECIMAL * (item_data->>'quantity')::INTEGER) as total_revenue,
    AVG((item_data->>'price')::DECIMAL) as avg_price
FROM orders,
LATERAL jsonb_array_elements(items) as item_data
WHERE status = 'completed'
AND created_at >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY item_data->>'sku', item_data->>'name', item_data->>'category'
ORDER BY total_quantity DESC;

-- =============================================================================
-- 15. INSERT INITIAL DATA - ข้อมูลเริ่มต้น
-- =============================================================================

-- Insert default users
INSERT INTO users (id, pin, role, name, permissions, is_active) VALUES
('550e8400-e29b-41d4-a716-446655440000', '1234', 'admin', 'Administrator', ARRAY['*'], true),
('550e8400-e29b-41d4-a716-446655440001', '1111', 'pos', 'POS Staff', ARRAY['pos', 'bills'], true),
('550e8400-e29b-41d4-a716-446655440002', '2222', 'kds', 'Kitchen Staff', ARRAY['kds'], true),
('550e8400-e29b-41d4-a716-446655440003', '3333', 'manager', 'Manager', ARRAY['manager', 'reports'], true)
ON CONFLICT (id) DO NOTHING;

-- Insert categories
INSERT INTO categories (name, name_en, order_index, color) VALUES
('ข้าวมันไก่', 'Chicken Rice', 1, '#761F1C'),
('เครื่องดื่ม', 'Beverages', 2, '#4ECDC4'),
('ชา', 'Tea', 3, '#FFE66D'),
('ของหวาน', 'Desserts', 4, '#FF6B6B'),
('เครื่องเคียง', 'Side Dishes', 5, '#95A5A6')
ON CONFLICT DO NOTHING;

-- Insert menu items
INSERT INTO menu_items (sku, name, price, category, station, image_url, image_alt, available, modifiers, preparation_time) VALUES
(
  'A001', 
  'ข้าวมันไก่ธรรมดา', 
  50.00, 
  'rice', 
  'kitchen',
  'https://images.unsplash.com/photo-1743790769102-d0856d701466?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxoYWluYW5lc2UlMjBjaGlja2VuJTIwcmljZSUyMHRoYWklMjBmb29kfGVufDF8fHx8MTc1NjcxMzI1NHww&ixlib=rb-4.1.0&q=80&w=400',
  'ข้าวมันไก่ธรรมดา',
  true,
  '[
    {"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0, "category": "sauce"},
    {"id": "sauce-2", "name": "น้ำจิ้มเขียว", "price": 0, "category": "sauce"},
    {"id": "extra-1", "name": "ไข่ลูกเขย", "price": 10, "category": "extra"}
  ]',
  8
),
(
  'A002', 
  'ข้าวมันไก่ย่าง', 
  55.00, 
  'rice', 
  'kitchen',
  'https://images.unsplash.com/photo-1615322712569-8eb81aa62f80?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxmcmllZCUyMGNoaWNrZW4lMjByaWNlJTIwYXNpYW4lMjBmb29kfGVufDF8fHx8MTc1NjcxMzI2Mnww&ixlib=rb-4.1.0&q=80&w=400',
  'ข้าวมันไก่ย่าง',
  true,
  '[
    {"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0, "category": "sauce"},
    {"id": "sauce-2", "name": "น้ำจิ้มเขียว", "price": 0, "category": "sauce"}
  ]',
  12
),
(
  'A003', 
  'ข้าวมันไก่ทอด', 
  60.00, 
  'rice', 
  'kitchen',
  'https://images.unsplash.com/photo-1615322712569-8eb81aa62f80?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxmcmllZCUyMGNoaWNrZW4lMjByaWNlJTIwYXNpYW4lMjBmb29kfGVufDF8fHx8MTc1NjcxMzI2Mnww&ixlib=rb-4.1.0&q=80&w=400',
  'ข้าวมันไก่ทอด',
  true,
  '[
    {"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0, "category": "sauce"},
    {"id": "sauce-2", "name": "น้ำจิ้มเขียว", "price": 0, "category": "sauce"}
  ]',
  15
),
(
  'A004', 
  'ข้าวมันไก่ผสม', 
  65.00, 
  'rice', 
  'kitchen',
  'https://images.unsplash.com/photo-1743790769102-d0856d701466?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxoYWluYW5lc2UlMjBjaGlja2VuJTIwcmljZSUyMHRoYWklMjBmb29kfGVufDF8fHx8MTc1NjcxMzI1NHww&ixlib=rb-4.1.0&q=80&w=400',
  'ข้าวมันไก่ผสม (ต้ม+ทอด)',
  true,
  '[
    {"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0, "category": "sauce"},
    {"id": "sauce-2", "name": "น้ำจิ้มเขียว", "price": 0, "category": "sauce"}
  ]',
  18
),
(
  'B001', 
  'ชาเย็น', 
  25.00, 
  'tea', 
  'tea',
  'https://images.unsplash.com/photo-1731139126173-44f512735854?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHx0aGFpJTIwaWNlZCUyMHRlYSUyMG9yYW5nZSUyMGRyaW5rfGVufDF8fHx8MTc1NjcxMzI1N3ww&ixlib=rb-4.1.0&q=80&w=400',
  'ชาเย็น',
  true,
  '[
    {"id": "size-s", "name": "เล็ก", "price": 0, "category": "size"},
    {"id": "size-l", "name": "ใหญ่", "price": 5, "category": "size"}
  ]',
  3
),
(
  'B002', 
  'ชาร้อน', 
  20.00, 
  'tea', 
  'tea',
  'https://images.unsplash.com/photo-1731139126173-44f512735854?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHx0aGFpJTIwaWNlZCUyMHRlYSUyMG9yYW5nZSUyMGRyaW5rfGVufDF8fHx8MTc1NjcxMzI1N3ww&ixlib=rb-4.1.0&q=80&w=400',
  'ชาร้อน',
  true,
  '[]',
  2
),
(
  'C001', 
  'น้ำเปล่า', 
  10.00, 
  'drink', 
  'tea',
  'https://images.unsplash.com/photo-1578662996442-48f60103fc96?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHx3YXRlciUyMGJvdHRsZXxlbnwxfHx8fDE3NTY3MTM0Njh8MA&ixlib=rb-4.1.0&q=80&w=400',
  'น้ำเปล่า',
  true,
  '[]',
  1
),
(
  'C002', 
  'โค้ก', 
  15.00, 
  'drink', 
  'tea',
  'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxjb2NhJTIwY29sYSUyMGRyaW5rfGVufDF8fHx8MTc1NjcxMzQ3MXww&ixlib=rb-4.1.0&q=80&w=400',
  'โค้ก',
  true,
  '[]',
  1
),
(
  'D001', 
  'ไข่ลูกเขย', 
  15.00, 
  'side', 
  'kitchen',
  'https://images.unsplash.com/photo-1670148449716-dc9d7090efed?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHx0aGFpJTIwZGVzc2VydCUyMGVnZ3xlbnwxfHx8fDE3NTY3MTM0NzV8MA&ixlib=rb-4.1.0&q=80&w=400',
  'ไข่ลูกเขย',
  true,
  '[]',
  5
),
(
  'D002', 
  'ตับไก่', 
  20.00, 
  'side', 
  'kitchen',
  'https://images.unsplash.com/photo-1721665014949-04e3b0b6d0b4?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxjaGlja2VuJTIwbGl2ZXIlMjB0aGFpfGVufDF8fHx8MTc1NjcxMzQ3OHww&ixlib=rb-4.1.0&q=80&w=400',
  'ตับไก่',
  true,
  '[]',
  8
)
ON CONFLICT (sku) DO NOTHING;

-- Insert system settings
INSERT INTO settings (key, value, description) VALUES
(
  'store_info',
  '{
    "name": "เสน่ห์ข้าวมันไก่",
    "address": "123 ถนนสุขุมวิท กรุงเทพฯ 10110", 
    "phone": "02-123-4567",
    "tax_rate": 0.07,
    "currency": "THB"
  }',
  'ข้อมูลร้านค้า'
),
(
  'kds_settings',
  '{
    "sla_minutes": 15,
    "auto_close_ready_tickets": true,
    "sound_alerts": true,
    "priority_colors": {
      "normal": "#22c55e",
      "high": "#f59e0b", 
      "urgent": "#ef4444"
    }
  }',
  'การตั้งค่า Kitchen Display System'
),
(
  'pos_settings',
  '{
    "auto_save_interval": 300000,
    "receipt_footer": "ขอบคุณที่ใช้บริการ",
    "default_preparation_time": 10,
    "enable_table_service": true
  }',
  'การตั้งค่า Point of Sale'
),
(
  'business_hours',
  '{
    "monday": {"open": "07:00", "close": "20:00", "closed": false},
    "tuesday": {"open": "07:00", "close": "20:00", "closed": false},
    "wednesday": {"open": "07:00", "close": "20:00", "closed": false},
    "thursday": {"open": "07:00", "close": "20:00", "closed": false},
    "friday": {"open": "07:00", "close": "20:00", "closed": false},
    "saturday": {"open": "07:00", "close": "20:00", "closed": false},
    "sunday": {"open": "08:00", "close": "19:00", "closed": false}
  }',
  'เวลาทำการ'
)
ON CONFLICT (key) DO NOTHING;

-- =============================================================================
-- 16. SAMPLE DATA - ข้อมูลตัวอย่างสำหรับทดสอบ
-- =============================================================================

-- สร้างออเดอร์ตัวอย่าง
DO $$
DECLARE
    sample_order_id UUID;
BEGIN
    -- สร้างออเดอร์ตัวอย่าง 1
    sample_order_id := uuid_generate_v4();
    
    INSERT INTO orders (
        id, queue_number, order_type, table_number, 
        items, subtotal, tax, total, status, created_by
    ) VALUES (
        sample_order_id,
        'A001',
        'dine-in',
        'A5',
        '[
            {
                "sku": "A001",
                "name": "ข้าวมันไก่ธรรมดา",
                "price": 50.00,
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
                "price": 25.00,
                "quantity": 1,
                "category": "tea",
                "station": "tea",
                "modifiers": []
            }
        ]',
        125.00,
        8.75,
        133.75,
        'confirmed',
        '550e8400-e29b-41d4-a716-446655440001'
    );
    
    -- สร้าง KDS tickets สำหรับออเดอร์นี้
    INSERT INTO kds_tickets (
        order_id, queue_number, station, items, 
        status, priority, order_type, table_number
    ) VALUES 
    (
        sample_order_id,
        'A001',
        'kitchen',
        '[
            {
                "sku": "A001",
                "name": "ข้าวมันไก่ธรรมดา", 
                "price": 50.00,
                "quantity": 2,
                "modifiers": [{"id": "sauce-1", "name": "น้ำจิ้มแดง", "price": 0}]
            }
        ]',
        'new',
        'normal',
        'dine-in',
        'A5'
    ),
    (
        sample_order_id,
        'A001',
        'tea',
        '[
            {
                "sku": "B001",
                "name": "ชาเย็น",
                "price": 25.00, 
                "quantity": 1,
                "modifiers": []
            }
        ]',
        'new',
        'normal',
        'dine-in',
        'A5'
    );
    
    -- สร้างการชำระเงิน
    INSERT INTO payments (
        order_id, method, amount, paid_by
    ) VALUES (
        sample_order_id,
        'cash',
        133.75,
        '550e8400-e29b-41d4-a716-446655440001'
    );
END $$;

-- คำนวณ daily summary สำหรับวันนี้
SELECT calculate_daily_summary();

-- =============================================================================
-- 17. VERIFICATION QUERIES - คำสั่งตรวจสอบ
-- =============================================================================

-- ตรวจสอบข้อมูลที่สร้างแล้ว
SELECT 'Users Count: ' || COUNT(*) FROM users;
SELECT 'Menu Items Count: ' || COUNT(*) FROM menu_items;
SELECT 'Categories Count: ' || COUNT(*) FROM categories;
SELECT 'Orders Count: ' || COUNT(*) FROM orders;
SELECT 'KDS Tickets Count: ' || COUNT(*) FROM kds_tickets;
SELECT 'Payments Count: ' || COUNT(*) FROM payments;
SELECT 'Settings Count: ' || COUNT(*) FROM settings;

-- แสดงผลการ setup
SELECT '✅ Database setup completed successfully!' as status;

-- =============================================================================
-- เสร็จสิ้นการ Setup Database
-- =============================================================================