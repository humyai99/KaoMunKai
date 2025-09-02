import { useState, useEffect } from 'react'
import { supabase } from '../utils/supabase/config'
import { RealtimeChannel } from '@supabase/supabase-js'

// Types ที่ตรงกับ database schema
interface DatabaseOrder {
  id: string
  queue_number: string
  order_type: 'dine-in' | 'takeaway' | 'delivery'
  table_number?: string
  customer_name?: string
  customer_phone?: string
  platform?: string
  items: any[] // JSONB
  subtotal: number
  tax: number
  total: number
  status: 'draft' | 'pending' | 'confirmed' | 'preparing' | 'ready' | 'completed' | 'cancelled'
  notes?: string
  created_at: string
  updated_at: string
  created_by?: string
  completed_at?: string
}

export const useRealtimeOrders = () => {
  const [orders, setOrders] = useState<DatabaseOrder[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    let channel: RealtimeChannel

    const fetchOrders = async () => {
      try {
        const { data, error } = await supabase
          .from('orders')
          .select('*')
          .order('created_at', { ascending: false })

        if (error) throw error
        setOrders(data || [])
      } catch (err) {
        setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาด')
      } finally {
        setLoading(false)
      }
    }

    // Fetch initial data
    fetchOrders()

    // Subscribe to realtime changes
    channel = supabase
      .channel('orders_realtime')
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'orders',
        },
        (payload) => {
          console.log('Order realtime update:', payload)

          if (payload.eventType === 'INSERT') {
            setOrders(prev => [payload.new as DatabaseOrder, ...prev])
          } else if (payload.eventType === 'UPDATE') {
            setOrders(prev =>
              prev.map(order =>
                order.id === payload.new.id ? (payload.new as DatabaseOrder) : order
              )
            )
          } else if (payload.eventType === 'DELETE') {
            setOrders(prev =>
              prev.filter(order => order.id !== payload.old.id)
            )
          }
        }
      )
      .subscribe((status) => {
        console.log('Realtime subscription status:', status)
      })

    return () => {
      if (channel) {
        supabase.removeChannel(channel)
      }
    }
  }, [])

  // Helper functions
  const addOrder = async (orderData: Omit<DatabaseOrder, 'id' | 'created_at' | 'updated_at'>) => {
    try {
      const { data, error } = await supabase
        .from('orders')
        .insert([{
          ...orderData,
          created_at: new Date().toISOString(),
          updated_at: new Date().toISOString()
        }])
        .select()
        .single()

      if (error) throw error
      return data
    } catch (err) {
      setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการเพิ่มออเดอร์')
      throw err
    }
  }

  const updateOrder = async (id: string, updates: Partial<DatabaseOrder>) => {
    try {
      const { data, error } = await supabase
        .from('orders')
        .update({
          ...updates,
          updated_at: new Date().toISOString()
        })
        .eq('id', id)
        .select()
        .single()

      if (error) throw error
      return data
    } catch (err) {
      setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการอัปเดตออเดอร์')
      throw err
    }
  }

  const deleteOrder = async (id: string) => {
    try {
      const { error } = await supabase
        .from('orders')
        .delete()
        .eq('id', id)

      if (error) throw error
    } catch (err) {
      setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการลบออเดอร์')
      throw err
    }
  }

  const updateOrderStatus = async (id: string, status: DatabaseOrder['status']) => {
    return updateOrder(id, { status })
  }

  return {
    orders,
    loading,
    error,
    addOrder,
    updateOrder,
    deleteOrder,
    updateOrderStatus
  }
}