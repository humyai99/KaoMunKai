# แก้ไข npm install error

## ปัญหา
```
npm error code EINVALIDPACKAGENAME
npm error Invalid package name "jsr:" of package "jsr:@^supabase": name can only contain URL-friendly characters.
```

## วิธีแก้ไข

### 1. ลบ node_modules และ package-lock.json
```bash
rm -rf node_modules package-lock.json
# หรือใน Windows
rmdir /s node_modules
del package-lock.json
```

### 2. Clear npm cache
```bash
npm cache clean --force
```

### 3. ใช้ npm install ใหม่
```bash
npm install
```

### 4. หากยังไม่ได้ ให้ใช้ yarn แทน
```bash
npm install -g yarn
yarn install
```

### 5. หรือใช้ pnpm
```bash
npm install -g pnpm
pnpm install
```

## ไฟล์ที่สำคัญ
- ✅ `package.json` - ถูกต้องแล้ว
- ✅ `utils/supabase/info.tsx` - มี project ID และ anon key
- ✅ `utils/supabase/config.tsx` - กำหนดการเชื่อมต่อ Supabase

## หลังจากติดตั้งสำเร็จ
1. รัน `npm run dev` เพื่อทดสอบ
2. ตรวจสอบการเชื่อมต่อ Supabase ใน browser console
3. ใช้ฐานข้อมูลที่เราตั้งค่าไว้แล้ว