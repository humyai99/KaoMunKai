import { useState, useEffect } from 'react'
import { supabase, MenuItem, Category } from '../utils/supabase/config'
import { RealtimeChannel } from '@supabase/supabase-js'

export const useRealtimeMenu = () => {
  const [menuItems, setMenuItems] = useState<MenuItem[]>([])
  const [categories, setCategories] = useState<Category[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    let menuChannel: RealtimeChannel
    let categoryChannel: RealtimeChannel

    const fetchData = async () => {
      try {
        setLoading(true)

        // Fetch menu items
        const { data: menuData, error: menuError } = await supabase
          .from('menu_items')
          .select('*')
          .order('name')

        if (menuError) throw menuError

        // Fetch categories
        const { data: categoryData, error: categoryError } = await supabase
          .from('categories')
          .select('*')
          .order('order_index')

        if (categoryError) throw categoryError

        setMenuItems(menuData || [])
        setCategories(categoryData || [])
      } catch (err) {
        setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาด')
      } finally {
        setLoading(false)
      }
    }

    // Fetch initial data
    fetchData()

    // Subscribe to menu items changes
    menuChannel = supabase
      .channel('menu_items_realtime')
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'menu_items',
        },
        (payload) => {
          console.log('Menu realtime update:', payload)

          if (payload.eventType === 'INSERT') {
            setMenuItems(prev => [...prev, payload.new as MenuItem])
          } else if (payload.eventType === 'UPDATE') {
            setMenuItems(prev =>
              prev.map(item =>
                item.id === payload.new.id ? (payload.new as MenuItem) : item
              )
            )
          } else if (payload.eventType === 'DELETE') {
            setMenuItems(prev =>
              prev.filter(item => item.id !== payload.old.id)
            )
          }
        }
      )
      .subscribe()

    // Subscribe to categories changes
    categoryChannel = supabase
      .channel('categories_realtime')
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'categories',
        },
        (payload) => {
          console.log('Category realtime update:', payload)

          if (payload.eventType === 'INSERT') {
            setCategories(prev => [...prev, payload.new as Category])
          } else if (payload.eventType === 'UPDATE') {
            setCategories(prev =>
              prev.map(cat =>
                cat.id === payload.new.id ? (payload.new as Category) : cat
              )
            )
          } else if (payload.eventType === 'DELETE') {
            setCategories(prev =>
              prev.filter(cat => cat.id !== payload.old.id)
            )
          }
        }
      )
      .subscribe()

    return () => {
      if (menuChannel) supabase.removeChannel(menuChannel)
      if (categoryChannel) supabase.removeChannel(categoryChannel)
    }
  }, [])

  // Helper functions for menu management
  const addMenuItem = async (itemData: Omit<MenuItem, 'id' | 'created_at' | 'updated_at'>) => {
    try {
      const { data, error } = await supabase
        .from('menu_items')
        .insert([{
          ...itemData,
          created_at: new Date().toISOString(),
          updated_at: new Date().toISOString()
        }])
        .select()
        .single()

      if (error) throw error
      return data
    } catch (err) {
      setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการเพิ่มเมนู')
      throw err
    }
  }

  const updateMenuItem = async (id: string, updates: Partial<MenuItem>) => {
    try {
      const { data, error } = await supabase
        .from('menu_items')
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
      setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการแก้ไขเมนู')
      throw err
    }
  }

  const deleteMenuItem = async (id: string) => {
    try {
      const { error } = await supabase
        .from('menu_items')
        .delete()
        .eq('id', id)

      if (error) throw error
    } catch (err) {
      setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการลบเมนู')
      throw err
    }
  }

  const addCategory = async (categoryData: Omit<Category, 'id' | 'created_at'>) => {
    try {
      const { data, error } = await supabase
        .from('categories')
        .insert([{
          ...categoryData,
          created_at: new Date().toISOString()
        }])
        .select()
        .single()

      if (error) throw error
      return data
    } catch (err) {
      setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการเพิ่มหมวดหมู่')
      throw err
    }
  }

  const updateCategory = async (id: string, updates: Partial<Category>) => {
    try {
      const { data, error } = await supabase
        .from('categories')
        .update(updates)
        .eq('id', id)
        .select()
        .single()

      if (error) throw error
      return data
    } catch (err) {
      setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการแก้ไขหมวดหมู่')
      throw err
    }
  }

  const deleteCategory = async (id: string) => {
    try {
      const { error } = await supabase
        .from('categories')
        .delete()
        .eq('id', id)

      if (error) throw error
    } catch (err) {
      setError(err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการลบหมวดหมู่')
      throw err
    }
  }

  return {
    menuItems,
    categories,
    loading,
    error,
    addMenuItem,
    updateMenuItem,
    deleteMenuItem,
    addCategory,
    updateCategory,
    deleteCategory,
    refetch: fetchData
  }
}