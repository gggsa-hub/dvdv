# Pro Studio Tablet — แอพ iPad แท้ (SwiftUI) + สร้างไฟล์ .ipa ผ่าน GitHub Actions

## วิธีสร้างไฟล์ `.ipa` บน Windows (ไม่ต้องมีเครื่อง Mac)

1. **สร้าง Repository ใหม่บน GitHub** (ตั้งเป็น Public จะใช้ macOS Runner ฟรี)
2. **อัปโหลดไฟล์ทั้งหมดในโฟลเดอร์นี้ขึ้น GitHub** (ต้องมีโฟลเดอร์ `.github/workflows/build-ipa.yml`, `project.yml`, และ `Sources/`)
3. ไปที่แท็บ **Actions** บน GitHub -> คลิก **Build ProStudioTablet IPA (Sideloadly)** -> รอประมาณ 3–4 นาที
4. เมื่อขึ้นเครื่องหมายถูกสีเขียว ให้เลื่อนลงด้านล่างในหน้า Build นั้นแล้วดาวน์โหลดไฟล์ **ProStudioTablet-iPad-IPA** (แตกไฟล์จะได้ `ProStudioTablet.ipa`)

## วิธีติดตั้งไฟล์ `.ipa` ลง iPad ด้วย Sideloadly บน Windows

1. ดาวน์โหลดและเปิดโปรแกรม **Sideloadly** บน Windows (ต้องมี iTunes / Apple Devices ติดตั้งไว้)
2. เสียบสาย USB-C / Lightning จาก iPad เข้าคอม -> กด **เชื่อถือ (Trust)** บน iPad
3. ลากไฟล์ `ProStudioTablet.ipa` วางลงใน Sideloadly -> ใส่ Apple ID ของคุณ -> กด **Start**
4. เมื่อติดตั้งเสร็จ บน iPad ไปที่ **การตั้งค่า (Settings) > ทั่วไป (General) > VPN และการจัดการอุปกรณ์ (VPN & Device Management)** -> แตะ Apple ID ของคุณ -> กด **เชื่อถือ (Trust)**
5. เปิดแอพ **Pro Studio Tablet** บน iPad แล้วกรอก IP จากโปรแกรมฝั่ง Windows (`iPadPenTablet_Windows_v10_DirectConnect.zip`) เช่น `192.168.137.1:8765` กดเชื่อมต่อและเริ่มวาดได้เลย!
