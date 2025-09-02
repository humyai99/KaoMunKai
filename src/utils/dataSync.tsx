import { supabase, Order, MenuItem, Category } from './supabase/config'

// Utility สำหรับ sync ข้อมูลจาก localStorage ไป Supabase
export class DataSyncManager {
  
  // ย้ายข้อมูลออเดอร์จาก localStorage ไป Supabase
  static async migrateOrdersFromLocalStorage() {
    try {
      const localOrders = localStorage.getItem('pos-orders')
      if (!localOrders) return { success: true, migrated: 0 }

      const orders: Order[] = JSON.parse(localOrders)
      
      if (orders.length === 0) return { success: true, migrated: 0 }

      // ตรวจสอบว่ามีข้อมูลใน Supabase แล้วหรือไม่
      const { data: existingOrders } = await supabase
        .from('orders')
        .select('order_number')

      const existingOrderNumbers = new Set(
        existingOrders?.map(o => o.order_number) || []
      )

      // กรองออเดอร์ที่ยังไม่มีใน Supabase
      const newOrders = orders.filter(order => 
        !existingOrderNumbers.has(order.order_number)
      )

      if (newOrders.length === 0) return { success: true, migrated: 0 }

      // Insert ข้อมูลใหม่
      const { error } = await supabase
        .from('orders')
        .insert(newOrders.map(order => ({
          id: order.id,
          order_number: order.order_number,
          table_number: order.table_number,
          items: order.items,
          total_amount: order.total_amount,
          status: order.status,
          station: order.station,
          created_at: order.created_at,
          updated_at: order.updated_at,
          paid: order.paid,
          payment_method: order.payment_method,
          notes: order.notes
        })))

      if (error) throw error

      return { success: true, migrated: newOrders.length }
    } catch (error) {
      console.error('Migration error:', error)
      return { success: false, error: error.message }
    }
  }

  // ย้ายข้อมูลเมนูจาก localStorage ไป Supabase
  static async migrateMenuFromLocalStorage() {
    try {
      const localMenu = localStorage.getItem('pos-menu')
      const localCategories = localStorage.getItem('pos-categories')
      
      if (!localMenu && !localCategories) return { success: true, migrated: 0 }

      let migratedCount = 0

      // Migrate categories
      if (localCategories) {
        const categories: Category[] = JSON.parse(localCategories)
        
        const { data: existingCategories } = await supabase
          .from('categories')
          .select('name')

        const existingCategoryNames = new Set(
          existingCategories?.map(c => c.name) || []
        )

        const newCategories = categories.filter(cat => 
          !existingCategoryNames.has(cat.name)
        )

        if (newCategories.length > 0) {
          const { error } = await supabase
            .from('categories')
            .insert(newCategories)

          if (error) throw error
          migratedCount += newCategories.length
        }
      }

      // Migrate menu items
      if (localMenu) {
        const menuItems: MenuItem[] = JSON.parse(localMenu)
        
        const { data: existingItems } = await supabase
          .from('menu_items')
          .select('name')

        const existingItemNames = new Set(
          existingItems?.map(item => item.name) || []
        )

        const newItems = menuItems.filter(item => 
          !existingItemNames.has(item.name)
        )

        if (newItems.length > 0) {
          const { error } = await supabase
            .from('menu_items')
            .insert(newItems.map(item => ({
              id: item.id,
              name: item.name,
              name_en: item.name_en,
              category: item.category,
              price: item.price,
              image_url: item.image_url,
              available: item.available,
              description: item.description,
              station: item.station,
              preparation_time: item.preparation_time,
              created_at: item.created_at,
              updated_at: item.updated_at
            })))

          if (error) throw error
          migratedCount += newItems.length
        }
      }

      return { success: true, migrated: migratedCount }
    } catch (error) {
      console.error('Menu migration error:', error)
      return { success: false, error: error.message }
    }
  }

  // สำรองข้อมูลจาก Supabase ไป localStorage (สำหรับใช้งานออฟไลน์)
  static async backupToLocalStorage() {
    try {
      // Backup orders
      const { data: orders, error: ordersError } = await supabase
        .from('orders')
        .select('*')

      if (ordersError) throw ordersError

      // Backup menu items
      const { data: menuItems, error: menuError } = await supabase
        .from('menu_items')
        .select('*')

      if (menuError) throw menuError

      // Backup categories
      const { data: categories, error: categoriesError } = await supabase
        .from('categories')
        .select('*')

      if (categoriesError) throw categoriesError

      // Save to localStorage
      localStorage.setItem('pos-orders-backup', JSON.stringify(orders || []))
      localStorage.setItem('pos-menu-backup', JSON.stringify(menuItems || []))
      localStorage.setItem('pos-categories-backup', JSON.stringify(categories || []))

      return { success: true }
    } catch (error) {
      console.error('Backup error:', error)
      return { success: false, error: error.message }
    }
  }

  // โหลดข้อมูลจาก localStorage เมื่อออฟไลน์
  static loadFromLocalStorageBackup() {
    try {
      const orders = JSON.parse(localStorage.getItem('pos-orders-backup') || '[]')
      const menuItems = JSON.parse(localStorage.getItem('pos-menu-backup') || '[]')
      const categories = JSON.parse(localStorage.getItem('pos-categories-backup') || '[]')

      return {
        orders,
        menuItems,
        categories
      }
    } catch (error) {
      console.error('Load backup error:', error)
      return {
        orders: [],
        menuItems: [],
        categories: []
      }
    }
  }

  // ตรวจสอบการเชื่อมต่อและ sync ข้อมูล
  static async checkConnectionAndSync() {
    try {
      // Test connection
      const { data, error } = await supabase
        .from('orders')
        .select('id')
        .limit(1)

      if (error) throw error

      // Connection successful, perform migration if needed
      const orderMigration = await this.migrateOrdersFromLocalStorage()
      const menuMigration = await this.migrateMenuFromLocalStorage()
      
      // Backup current data
      await this.backupToLocalStorage()

      return {
        connected: true,
        ordersMigrated: orderMigration.migrated || 0,
        menuMigrated: menuMigration.migrated || 0
      }
    } catch (error) {
      console.error('Connection test failed:', error)
      return {
        connected: false,
        error: error.message
      }
    }
  }
}