import { useState, useEffect } from 'react'
import { supabase } from '../utils/supabase/config'
import { Wifi, WifiOff } from 'lucide-react'

export const RealtimeStatus = () => {
  const [isConnected, setIsConnected] = useState(false)
  const [isOnline, setIsOnline] = useState(navigator.onLine)

  useEffect(() => {
    // Monitor network status
    const handleOnline = () => setIsOnline(true)
    const handleOffline = () => setIsOnline(false)

    window.addEventListener('online', handleOnline)
    window.addEventListener('offline', handleOffline)

    // Monitor Supabase connection
    const channel = supabase
      .channel('connection_test')
      .on('presence', { event: 'sync' }, () => {
        setIsConnected(true)
      })
      .subscribe((status) => {
        setIsConnected(status === 'SUBSCRIBED')
      })

    return () => {
      window.removeEventListener('online', handleOnline)
      window.removeEventListener('offline', handleOffline)
      supabase.removeChannel(channel)
    }
  }, [])

  if (!isOnline) {
    return (
      <div className="flex items-center gap-2 px-3 py-1 bg-gray-100 text-gray-600 rounded-full text-sm">
        <WifiOff className="w-4 h-4" />
        <span>ออฟไลน์</span>
      </div>
    )
  }

  return (
    <div className={`flex items-center gap-2 px-3 py-1 rounded-full text-sm ${
      isConnected 
        ? 'bg-green-100 text-green-700' 
        : 'bg-yellow-100 text-yellow-700'
    }`}>
      <Wifi className="w-4 h-4" />
      <span>{isConnected ? 'เชื่อมต่อแล้ว' : 'กำลังเชื่อมต่อ...'}</span>
    </div>
  )
}