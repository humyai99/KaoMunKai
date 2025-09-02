# 🗄️ คู่มือการ Setup Database สำหรับ POS เสน่ห์ข้าวมันไก่

## 📋 ขั้นตอนการติดตั้งแบบละเอียด

### 1. สร้าง Supabase Project
1. ไปที่ [supabase.com](https://supabase.com)
2. สร้างโปรเจ็คใหม่ชื่อ `sanae-chicken-rice-pos`
3. เลือก Region: `Southeast Asia (Singapore)`
4. รอให้สร้างเสร็จ (2-3 นาที)

### 2. รัน SQL Scripts ตามลำดับ

#### ขั้นตอนที่ 1: Setup หลัก (แก้ไข Syntax Error แล้ว)
```sql
-- ใช้ไฟล์ database-setup-fixed.sql แทน (แก้ไข syntax error แล้ว)
-- หรือใช้ database-setup.sql (ได้แก้ไขแล้ว)

-- ไฟล์นี้จะสร้าง:
-- - ตารางทั้งหมด (users, orders, menu_items, etc.)
-- - Indexes สำหรับ performance
-- - Functions และ Triggers (แก้ไข dollar-quote syntax)
-- - ข้อมูลเริ่มต้น (ผู้ใช้, เมนู, การตั้งค่า)
-- - RLS policies และ Realtime
```

#### ⚠️ หากพบ Syntax Error:
```sql
-- ERROR: 42601: syntax error at or near "$"
-- ใช้ไฟล์ database-setup-fixed.sql แทน
-- หรือรัน fix-daily-summary-function.sql
```

#### ขั้นตอนที่ 2: ข้อมูลตัวอย่าง
```sql
-- คัดลอกและรันไฟล์ sample-data.sql
-- ไฟล์นี้จะเพิ่ม:
-- - ออเดอร์ตัวอย่าง 5 รายการ
-- - KDS tickets
-- - ข้อมูล payments
-- - เมนูและผู้ใช้เพิ่มเติม
```

#### ขั้นตอนที่ 3: ทดสอบระบบ
```sql
-- ใช้ไฟล์ useful-queries.sql เพื่อทดสอบ
-- มี queries สำเร็จรูปสำหรับ:
-- - Dashboard
-- - KDS
-- - Bills Management
-- - Reports
-- - Analytics
```

## 🏗️ โครงสร้าง Database

### ตารางหลัก

| ตาราง | จุดประสงค์ | จำนวนฟิลด์ |
|--------|------------|-------------|
| `users` | ผู้ใช้งานระบบ | 9 ฟิลด์ |
| `orders` | ออเดอร์ | 15 ฟิลด์ |
| `menu_items` | รายการเมนู | 13 ฟิลด์ |
| `kds_tickets` | ตั๋วครัว/เครื่องดื่ม | 15 ฟิลด์ |
| `payments` | การชำระเงิน | 9 ฟิลด์ |
| `categories` | หมวดหมู่เมนู | 7 ฟิลด์ |
| `settings` | การตั้งค่าระบบ | 6 ฟิลด์ |
| `daily_summary` | สรุปยอดขายรายวัน | 9 ฟิลด์ |

### ความสัมพันธ์
```
users (1) ←→ (∞) orders
orders (1) ←→ (∞) payments
orders (1) ←→ (∞) kds_tickets
```

## 🔐 ข้อมูลเริ่มต้น

### ผู้ใช้งาน (PINs สำหรับทดสอบ)
| PIN | Role | ชื่อ | สิทธิ์ |
|-----|------|------|--------|
| `1234` | admin | Administrator | ทุกอย่าง |
| `1111` | pos | POS Staff | ขาย, บิล |
| `2222` | kds | Kitchen Staff | ครัว |
| `3333` | manager | Manager | รายงาน |

### เมนูตัวอย่าง
- **ข้าวมันไก่ธรรมดา** - ฿50
- **ข้าวมันไก่ย่าง** - ฿55  
- **ข้าวมันไก่ทอด** - ฿60
- **ข้าวมันไก่ผสม** - ฿65
- **ชาเย็น** - ฿25
- **น้ำเปล่า** - ฿10
- **โค้ก** - ฿15

## 🔧 ฟีเจอร์สำคัญ

### 1. Queue Number Generation
```sql
-- ฟังก์ชันสร้างหมายเลขคิว
SELECT generate_queue_number(); -- ผลลัพธ์: A001, A002, ...
```

### 2. Automatic Daily Summary
```sql
-- คำนวณสรุปยอดขายรายวัน
SELECT calculate_daily_summary();
SELECT calculate_daily_summary('2024-01-15'); -- วันที่เฉพาะ
```

### 3. SLA Monitoring
```sql
-- ตรวจสอบประสิทธิภาพครัว
SELECT * FROM kds_tickets_with_sla WHERE sla_status = 'overdue';
```

### 4. Payment Status Tracking
```sql
-- ตรวจสอบสถานะการชำระเงิน
SELECT * FROM orders_with_payment WHERE payment_status = 'unpaid';
```

## 📊 Realtime Features

### Tables ที่เปิดใช้ Realtime:
- ✅ `orders`
- ✅ `kds_tickets` 
- ✅ `menu_items`
- ✅ `categories`
- ✅ `payments`

### การใช้งาน Realtime ใน Frontend:
```typescript
// ตัวอย่าง subscription
const subscription = supabase
  .channel('orders_realtime')
  .on('postgres_changes', {
    event: '*',
    schema: 'public', 
    table: 'orders'
  }, (payload) => {
    console.log('Order updated:', payload)
  })
  .subscribe()
```

## 🚀 การใช้งานในโค้ด

### 1. แทนที่ localStorage ใน App.tsx
```typescript
// เปลี่ยนจาก localStorage เป็น Supabase
import { useRealtimeOrders } from './hooks/useRealtimeOrders'
import { useRealtimeMenu } from './hooks/useRealtimeMenu'

function App() {
  const { orders, addOrder, updateOrder } = useRealtimeOrders()
  const { menuItems, categories } = useRealtimeMenu()
  
  // ใช้ข้อมูลจาก Supabase แทน localStorage
}
```

### 2. การสร้างออเดอร์ใหม่
```typescript
const newOrder = await addOrder({
  queue_number: generateQueueNumber(),
  order_type: 'dine-in',
  table_number: 'A5',
  items: cartItems,
  subtotal: 100,
  tax: 7,
  total: 107,
  status: 'confirmed'
})
```

### 3. การอัปเดต KDS Ticket
```typescript
const updateTicketStatus = async (ticketId: string, status: string) => {
  await updateKDSTicket(ticketId, { 
    status,
    ...(status === 'in-progress' && { started_at: new Date().toISOString() }),
    ...(status === 'ready' && { ready_at: new Date().toISOString() })
  })
}
```

## 📈 Queries ที่มีประโยชน์

### Dashboard สดใหม่
```sql
-- ยอดขายวันนี้
SELECT 
  COUNT(*) as orders,
  SUM(total) as revenue
FROM orders 
WHERE DATE(created_at) = CURRENT_DATE 
AND status = 'completed';
```

### TOP 5 เมนูขายดี
```sql
SELECT 
  item_data->>'name' as menu_name,
  SUM((item_data->>'quantity')::INTEGER) as total_sold
FROM orders,
LATERAL jsonb_array_elements(items) as item_data
WHERE DATE(created_at) = CURRENT_DATE
GROUP BY item_data->>'name'
ORDER BY total_sold DESC
LIMIT 5;
```

### ประสิทธิภาพครัว
```sql
SELECT 
  station,
  COUNT(*) as total_tickets,
  AVG(EXTRACT(EPOCH FROM (ready_at - created_at))/60) as avg_time_minutes
FROM kds_tickets 
WHERE DATE(created_at) = CURRENT_DATE
AND status = 'ready'
GROUP BY station;
```

## 🔍 การแก้ไขปัญหา

### 1. Error: aggregate function calls cannot be nested
หากพบ error นี้ในฟังก์ชัน `calculate_daily_summary`:
```sql
-- รันไฟล์แก้ไข
-- คัดลอกและรัน fix-daily-summary-function.sql
```

### 2. Realtime ไม่ทำงาน
```sql
-- ตรวจสอบ realtime publication
SELECT * FROM pg_publication_tables WHERE pubname = 'supabase_realtime';

-- เพิ่มตารางใน realtime
ALTER PUBLICATION supabase_realtime ADD TABLE table_name;
```

### 3. Performance ช้า
```sql
-- ตรวจสอบ indexes
SELECT * FROM pg_indexes WHERE tablename = 'orders';

-- สร้าง index เพิ่ม
CREATE INDEX idx_orders_created_at_status ON orders(created_at, status);
```

### 4. RLS Policies
```sql
-- ตรวจสอบ policies
SELECT * FROM pg_policies WHERE tablename = 'orders';

-- สร้าง policy ใหม่
CREATE POLICY "Allow specific role" ON orders 
FOR ALL TO authenticated 
USING (auth.role() = 'manager');
```

## 📝 Environment Variables

แก้ไขไฟล์ `/utils/supabase/config.tsx`:
```typescript
const supabaseUrl = 'https://your-project-id.supabase.co'
const supabaseAnonKey = 'your-anon-key-here'
```

## 🎯 Tips สำหรับการใช้งาน

### ✅ ควรทำ
- ใช้ `useRealtimeOrders` และ `useRealtimeMenu` hooks
- ทดสอบ realtime ด้วยการเปิดหลายแท็บ
- ใช้ `useful-queries.sql` เป็นตัวอย่าง
- Backup ข้อมูลด้วย Export JSON

### ❌ ไม่ควรทำ  
- แก้ไข schema โดยตรงหลังจาก deploy
- ใช้ `localStorage` และ Supabase พร้อมกัน
- ลบข้อมูลใน production โดยไม่สำรอง
- เปิด RLS policies แบบ public ในการใช้งานจริง

## 🚀 การ Deploy

1. **Frontend**: Deploy ไปยัง Vercel
2. **Database**: ใช้ Supabase (ข้อมูลอยู่บน cloud)
3. **Environment Variables**:
   - `NEXT_PUBLIC_SUPABASE_URL`
   - `NEXT_PUBLIC_SUPABASE_ANON_KEY`

---

**พร้อมใช้งาน!** 🎉 ระบบ POS ของคุณพร้อม realtime และ professional database แล้ว!