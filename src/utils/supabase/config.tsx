import { createClient } from '@supabase/supabase-js'
import { projectId, publicAnonKey } from './info'

const supabaseUrl = `https://njpeglcrzztxnjgavcqr.supabase.co`
const supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5qcGVnbGNyenp0eG5qZ2F2Y3FyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTY3OTczMzUsImV4cCI6MjA3MjM3MzMzNX0.BBj1LeZQr7JE0Rvoi7F4ap6t_vKDa5jt1f2oI3Ue1CM'

export const supabase = createClient(supabaseUrl, supabaseAnonKey)

// Types สำหรับ Database Schema
export interface Order {
  id: string
  order_number: string
  table_number: string
  items: OrderItem[]
  total_amount: number
  status: 'pending' | 'preparing' | 'ready' | 'completed' | 'cancelled'
  station: 'kitchen' | 'drinks' | 'all'
  created_at: string
  updated_at: string
  paid: boolean
  payment_method?: 'cash' | 'card' | 'transfer'
  notes?: string
}

export interface OrderItem {
  id: string
  menu_id: string
  name: string
  price: number
  quantity: number
  category: string
  image_url?: string
  options?: string[]
  notes?: string
}

export interface MenuItem {
  id: string
  name: string
  name_en?: string
  category: string
  price: number
  image_url?: string
  available: boolean
  description?: string
  station: 'kitchen' | 'drinks' | 'all'
  preparation_time?: number
  created_at: string
  updated_at: string
}

export interface Category {
  id: string
  name: string
  name_en?: string
  order_index: number
  color?: string
  created_at: string
}

// Database Schema Helper
export const createTables = async () => {
  // สร้างตารางต่างๆ ใน Supabase Dashboard
  console.log('กรุณาสร้างตารางเหล่านี้ใน Supabase Dashboard:')
  console.log(`
    -- Orders table
    CREATE TABLE orders (
      id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
      order_number TEXT NOT NULL,
      table_number TEXT NOT NULL,
      items JSONB NOT NULL DEFAULT '[]',
      total_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'preparing', 'ready', 'completed', 'cancelled')),
      station TEXT NOT NULL DEFAULT 'all' CHECK (station IN ('kitchen', 'drinks', 'all')),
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
      station TEXT NOT NULL DEFAULT 'kitchen' CHECK (station IN ('kitchen', 'drinks', 'all')),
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

    -- Create policies (อนุญาตทุกคนอ่าน/เขียนได้ สำหรับ demo)
    CREATE POLICY "Enable all operations for all users" ON orders FOR ALL USING (true);
    CREATE POLICY "Enable all operations for all users" ON menu_items FOR ALL USING (true);
    CREATE POLICY "Enable all operations for all users" ON categories FOR ALL USING (true);

    -- Enable realtime
    ALTER PUBLICATION supabase_realtime ADD TABLE orders;
    ALTER PUBLICATION supabase_realtime ADD TABLE menu_items;
    ALTER PUBLICATION supabase_realtime ADD TABLE categories;
  `)
}