# 🚀 คู่มือการเพิ่มฟีเจอร์ Realtime ด้วย Supabase

## 📋 ขั้นตอนการติดตั้ง

### 1. สร้างโปรเจ็ค Supabase
1. ไปที่ [supabase.com](https://supabase.com) และสร้างบัญชี
2. คลิก "New Project"
3. ตั้งชื่อโปรเจ็ค: `เสน่ห์ข้าวมันไก่-pos`
4. เลือก Region ที่ใกล้ที่สุด (Singapore สำหรับไทย)
5. รอการสร้างโปรเจ็ค (2-3 นาที)

### 2. ตั้งค่า Database Schema
1. เข้าไปที่ Dashboard > SQL Editor
2. คัดลอกและรันคำสั่ง SQL นี้:

```sql
-- Orders table
CREATE TABLE orders (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  order_number TEXT NOT NULL,
  table_number TEXT NOT NULL,
  items JSONB NOT NULL DEFAULT '[]',
  total_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'pending' 
    CHECK (status IN ('pending', 'preparing', 'ready', 'completed', 'cancelled')),
  station TEXT NOT NULL DEFAULT 'all' 
    CHECK (station IN ('kitchen', 'drinks', 'all')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  paid BOOLEAN DEFAULT FALSE,
  payment_method TEXT CHECK (payment_method IN ('cash', 'card', 'transfer')),
  notes TEXT
);

-- Menu items table
CREATE TABLE menu_items (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  name_en TEXT,
  category TEXT NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  image_url TEXT,
  available BOOLEAN DEFAULT TRUE,
  description TEXT,
  station TEXT NOT NULL DEFAULT 'kitchen' 
    CHECK (station IN ('kitchen', 'drinks', 'all')),
  preparation_time INTEGER DEFAULT 10,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Categories table
CREATE TABLE categories (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  name_en TEXT,
  order_index INTEGER NOT NULL DEFAULT 0,
  color TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE menu_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;

-- Create policies (อนุญาทุกคนอ่าน/เขียนได้ สำหรับ demo)
CREATE POLICY "Enable all operations for all users" ON orders 
  FOR ALL USING (true);
CREATE POLICY "Enable all operations for all users" ON menu_items 
  FOR ALL USING (true);
CREATE POLICY "Enable all operations for all users" ON categories 
  FOR ALL USING (true);

-- Enable realtime
ALTER PUBLICATION supabase_realtime ADD TABLE orders;
ALTER PUBLICATION supabase_realtime ADD TABLE menu_items;
ALTER PUBLICATION supabase_realtime ADD TABLE categories;
```

### 3. ติดตั้ง Dependencies

```bash
npm install @supabase/supabase-js
```

### 4. ตั้งค่า Environment Variables
1. ไปที่ Dashboard > Settings > API
2. คัดลอก `Project URL` และ `anon/public key`
3. แก้ไขไฟล์ `/utils/supabase/config.tsx`:

```typescript
const supabaseUrl = 'https://your-project.supabase.co'
const supabaseAnonKey = 'your-anon-key-here'
```

### 5. เพิ่มข้อมูลตัวอย่าง
รันคำสั่ง SQL นี้เพื่อเพิ่มข้อมูลตัวอย่าง:

```sql
-- เพิ่มหมวดหมู่
INSERT INTO categories (name, name_en, order_index, color) VALUES
('ข้าวมันไก่', 'Chicken Rice', 1, '#FF6B6B'),
('เครื่องดื่ม', 'Beverages', 2, '#4ECDC4'),
('ของหวาน', 'Desserts', 3, '#FFE66D');

-- เพิ่มเมนู
INSERT INTO menu_items (name, category, price, station, preparation_time) VALUES
('ข้าวมันไก่ต้ม', 'ข้าวมันไก่', 45.00, 'kitchen', 8),
('ข้าวมันไก่ทอด', 'ข้าวมันไก่', 50.00, 'kitchen', 12),
('น้ำใส', 'เครื่องดื่ม', 10.00, 'drinks', 2),
('โค้ก', 'เครื่องดื่ม', 15.00, 'drinks', 2);
```

## 🔄 การใช้งาน Realtime Hooks

### ในคอมโพเนนต์ POS
```typescript
import { useRealtimeOrders } from '../hooks/useRealtimeOrders'

function POSComponent() {
  const {
    orders,
    loading,
    addOrder,
    updateOrderStatus,
    markOrderAsPaid
  } = useRealtimeOrders()

  const handleNewOrder = async (orderData) => {
    try {
      await addOrder({
        order_number: `#${Date.now()}`,
        table_number: '5',
        items: cartItems,
        total_amount: total,
        status: 'pending',
        station: 'kitchen',
        paid: false
      })
      // ออเดอร์จะอัปเดทแบบ realtime ทุกอุปกรณ์!
    } catch (error) {
      console.error('Error adding order:', error)
    }
  }

  return (
    <div>
      {orders.map(order => (
        <OrderCard 
          key={order.id} 
          order={order}
          onUpdateStatus={updateOrderStatus}
        />
      ))}
    </div>
  )
}
```

### ในคอมโพเนนต์ Kitchen Display
```typescript
import { useRealtimeOrders } from '../hooks/useRealtimeOrders'

function KitchenDisplay() {
  const { orders, updateOrderStatus } = useRealtimeOrders()

  // กรองเฉพาะออเดอร์ของครัว
  const kitchenOrders = orders.filter(order => 
    order.station === 'kitchen' || order.station === 'all'
  )

  const handleStatusChange = async (orderId, newStatus) => {
    await updateOrderStatus(orderId, newStatus)
    // อัปเดทจะส่งไปทุกหน้าจอทันที!
  }

  return (
    <div className="grid grid-cols-3 gap-4">
      <div>
        <h3>รอทำ</h3>
        {kitchenOrders
          .filter(order => order.status === 'pending')
          .map(order => <OrderCard key={order.id} order={order} />)
        }
      </div>
      {/* ... */}
    </div>
  )
}
```

## 📱 Migration จาก localStorage

หากคุณมีข้อมูลใน localStorage อยู่แล้ว สามารถย้ายข้อมูลได้:

```typescript
import { DataSyncManager } from '../utils/dataSync'

// ใช้งานครั้งเดียวเพื่อย้ายข้อมูล
const handleMigration = async () => {
  const result = await DataSyncManager.checkConnectionAndSync()
  
  if (result.connected) {
    console.log(`ย้ายออเดอร์แล้ว: ${result.ordersMigrated} รายการ`)
    console.log(`ย้ายเมนูแล้ว: ${result.menuMigrated} รายการ`)
  }
}
```

## 🌐 Status การเชื่อมต่อ

เพิ่มคอมโพเนนต์แสดงสถานะการเชื่อมต่อ:

```typescript
import { RealtimeStatus } from '../components/RealtimeStatus'

function App() {
  return (
    <div>
      <header>
        <h1>เสน่ห์ข้าวมันไก่ POS</h1>
        <RealtimeStatus />
      </header>
      {/* ... */}
    </div>
  )
}
```

## 🚀 Deploy ไปยัง Vercel

1. Push code ไป GitHub
2. เข้า vercel.com และเชื่อมต่อกับ GitHub repo
3. เพิ่ม Environment Variables:
   - `NEXT_PUBLIC_SUPABASE_URL`
   - `NEXT_PUBLIC_SUPABASE_ANON_KEY`
4. Deploy!

## 💡 Tips สำหรับการใช้งาน

### ✅ ข้อดีของ Realtime
- ออเดอร์ใหม่ปรากฏทันทีในครัว
- อัปเดทสถานะ sync ทุกหน้าจอ
- หลายคนใช้ POS พร้อมกันได้
- Dashboard อัปเดทแบบ realtime

### ⚠️ ข้อควรระวัง
- ต้องมีอินเทอร์เน็ต
- ข้อมูลเก่าใน localStorage จะไม่ sync อัตโนมัติ
- ต้องจัดการ offline mode เพิ่มเติม

### 🔧 การแก้ไขปัญหา
- ถ้า realtime ไม่ทำงาน: ตรวจสอบ Network tab ใน browser
- ถ้า API Error: ตรวจสอบ RLS policies
- ถ้า slow performance: เพิ่ม database indexes

---

**พร้อมแล้ว!** 🎉 ระบบ POS ของคุณสามารถทำงาน realtime แบบมืออาชีพได้แล้ว!