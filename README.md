# stock-check-mobile

แอปพลิเคชันมือถือแบบ Cross-Platform สำหรับตรวจสอบยอดสต็อกสินค้า แจ้งเตือนของใกล้หมด และทำรายการรับเข้า-เบิกออกสินค้าแบบเรียลไทม์ พัฒนาด้วย **Flutter (Dart)** เชื่อมต่อกับระบบหลังบ้านผ่าน **REST API** และฐานข้อมูล **PostgreSQL**

> **ความเชื่อมโยงในชุดพอร์ตโฟลิโอ:** โปรเจกต์นี้เป็นแอปพลิเคชันฝั่ง Mobile Client ที่ต่อยอดและใช้งานฐานข้อมูลร่วมกับระบบหลังบ้านในโปรเจกต์ [`stock-in-out-web`](https://github.com/katharsis001/stock-in-out-web) ผ่าน JWT Bearer Authentication และ REST API เดียวกันแบบครบวงจร

---

## ฟีเจอร์หลัก (Key Features)

- **ระบบเข้าสู่ระบบและจดจำสิทธิ์ (JWT Authentication & Session Persistence):** ยืนยันตัวตนผ่าน `POST /api/auth/login` และจัดเก็บ `JWT Bearer Token` ไว้ในเครื่องอย่างปลอดภัยด้วย `SharedPreferences` ไม่ต้องล็อกอินซ้ำทุกครั้งที่เปิดแอปใหม่
- **ตรวจสอบรายการสต็อกและค้นหาทันใจ (Real-Time Stock List & Debounced Search):** ค้นหาสินค้าด้วยรหัส `SKU` หรือชื่อสินค้าแบบหน่วงเวลาอัตโนมัติ (Debounce 350ms) เพื่อลดภาระการยิง API ซ้ำซ้อน พร้อมรองรับการดึงหน้าจอลงเพื่อรีเฟรช (`Pull-to-Refresh`)
- **ระบบแจ้งเตือนและกรองสินค้าใกล้หมด (Low-Stock Alert & Filter):** แสดงป้ายแจ้งเตือนสีแดง (`ใกล้หมด!`) ทันทีเมื่อยอดคงเหลือต่ำกว่าหรือเท่ากับเกณฑ์ขั้นต่ำ (`quantity <= min_stock`) พร้อมปุ่มกรองดูเฉพาะรายการที่ต้องสั่งเติม
- **รับเข้า-เบิกออกเชื่อมฐานข้อมูลจริง (Transactional Stock IN / OUT):** ทำรายการรับเข้า (`IN`) และเบิกออก (`OUT`) พร้อมระบุหมายเหตุผ่าน `POST /api/movements` ซึ่งทำงานร่วมกับ Database Transaction (`BEGIN / FOR UPDATE / COMMIT / ROLLBACK`) ของฝั่งเซิร์ฟเวอร์ ป้องกันยอดสต็อกติดลบ 100%
- **ตรวจสอบประวัติย้อนหลัง (Movement History):** ดูประวัติการรับเข้า-เบิกออกล่าสุด 50 รายการ พร้อมระบุชื่อผู้ทำรายการ จำนวน และวันเวลาตามเวลาท้องถิ่น

---

## สถาปัตยกรรมการเชื่อมต่อ (System Architecture)

```text
+-----------------------------------+        HTTP REST API + JWT         +----------------------------------+
|  Flutter App (Android Emulator)   |  ------------------------------->  |   Node.js + Express.js Server    |
|  stock-check-mobile               |     http://10.0.2.2:3000/api       |   stock-in-out-web (Port 3000)   |
+-----------------------------------+                                    +-----------------+----------------+
                                                                                           |
                                                                                           | SQL (pg Pool)
                                                                                           v
                                                                         +----------------------------------+
                                                                         |   PostgreSQL Database (Port 5432)|
                                                                         |   stock_in_out_db                |
                                                                         +----------------------------------+
```

- **หมายเหตุเครือข่ายบน Android Emulator:** ในเครื่องจำลอง Android ที่อยู่ `localhost` (`127.0.0.1`) จะหมายถึงตัวมือถือจำลองเอง แอปจึงกำหนดปลายทางไปที่ `http://10.0.2.2:3000/api` ซึ่งเป็น Loopback Alias มาตรฐานของ Android Emulator สำหรับชี้กลับมายัง `localhost:3000` บนเครื่องคอมพิวเตอร์หลัก

---

## เทคโนโลยีที่ใช้ (Tech Stack)

- **Mobile Framework & Language:** Flutter (Material Design 3), Dart
- **Networking & Serialization:** `http` (REST API Client + UTF-8 JSON Decoding)
- **Local Storage:** `shared_preferences` (จัดเก็บ JWT Token และข้อมูลผู้ใช้เบื้องต้น)
- **Testing & Quality:** `flutter_test` (Widget & Model Unit Tests), `flutter_lints`
- **Backend API & Database:** เชื่อมต่อกับ [`stock-in-out-web`](https://github.com/katharsis001/stock-in-out-web) (Node.js, Express.js, PostgreSQL)

---

## โครงสร้างโปรเจกต์ (Project Structure)

```text
stock-check-mobile/
├── android/                        # การตั้งค่าฝั่ง Android (เปิด usesCleartextTraffic สำหรับทดสอบ Local API)
├── ios/                            # โครงสร้างฝั่ง iOS (Cross-Platform Mobile)
├── lib/
│   ├── main.dart                   # จุดเริ่มต้นแอป (StockCheckApp) และตัวเช็กสิทธิ์อัตโนมัติ (AuthGate)
│   ├── models/
│   │   └── stock_models.dart       # โมเดลแปลงข้อมูล JSON (UserSession, Product, StockMovement)
│   ├── services/
│   │   └── api_service.dart        # ตัวจัดการยิง HTTP REST API, จัดการ Error และแนบ JWT Bearer Token
│   └── screens/
│       ├── login_screen.dart       # หน้าจอเข้าสู่ระบบ
│       ├── stock_list_screen.dart  # หน้าหลักแสดงรายการสินค้า ค้นหา กรองของใกล้หมด และรับเข้า/เบิกออก
│       └── movement_history_screen.dart # หน้าแสดงประวัติความเคลื่อนไหวล่าสุด 50 รายการ
├── test/
│   └── widget_test.dart            # ชุดทดสอบอัตโนมัติสำหรับหน้า Login และการแปลงข้อมูลโมเดล
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

---

## สรุปช่องทาง API ที่เชื่อมต่อใช้งาน (Connected REST API Endpoints)

| Method | Endpoint | หน้าที่ในแอปมือถือ | Header `Authorization` |
| :--- | :--- | :--- | :---: |
| `POST` | `/api/auth/login` | ตรวจสอบชื่อผู้ใช้/รหัสผ่าน และรับ JWT Token | ไม่ต้อง |
| `GET` | `/api/products` | ดึงรายการสินค้าทั้งหมด ค้นหา (`?search=`) และกรองของใกล้หมด (`?lowStock=true`) | `Bearer <JWT>` |
| `POST` | `/api/movements` | บันทึกรายการรับเข้า (`IN`) หรือเบิกออก (`OUT`) พร้อมหมายเหตุ | `Bearer <JWT>` |
| `GET` | `/api/movements` | ดึงประวัติความเคลื่อนไหวสต็อก 50 รายการล่าสุด | `Bearer <JWT>` |

---

## วิธีติดตั้งและรันโปรเจกต์ (Installation & Usage)

### สิ่งที่ต้องมีในเครื่อง (Prerequisites)
1. **ระบบหลังบ้าน [`stock-in-out-web`](https://github.com/katharsis001/stock-in-out-web)** ที่ตั้งค่าฐานข้อมูล PostgreSQL (`stock_in_out_db`) เรียบร้อยแล้ว
2. **Flutter SDK** (Channel Stable)
3. **Android Studio** พร้อม **Android SDK** และเครื่องจำลอง **Android Emulator (AVD)**

### ขั้นตอนการรันทดสอบ

1. **เปิดเซิร์ฟเวอร์ Backend รอไว้ที่พอร์ต `3000`**
   ```bash
   cd stock-in-out-web
   npm run dev
   ```

2. **โคลนโปรเจกต์แอปมือถือและติดตั้งแพ็กเกจ**
   ```bash
   git clone https://github.com/katharsis001/stock-check-mobile.git
   cd stock-check-mobile
   flutter pub get
   ```

3. **เปิดเครื่องจำลอง Android Emulator และสั่งรันแอป**
   เปิด Android Emulator ผ่าน Android Studio (Virtual Device Manager) จนบูตเข้าหน้าโฮมเสร็จ จากนั้นรันคำสั่ง:
   ```bash
   flutter devices
   flutter run
   ```
   ใช้บัญชีทดสอบจากระบบหลังบ้านเพื่อเข้าใช้งาน:
   - **ผู้ดูแลระบบ:** `admin` / รหัสผ่าน `admin1234`
   - **พนักงานคลัง:** `staff01` / รหัสผ่าน `staff1234`

4. **การตรวจสอบคุณภาพโค้ดและรันชุดทดสอบอัตโนมัติ**
   ```bash
   flutter analyze
   flutter test
   ```

---

## ที่มาของข้อมูลและหลักจริยธรรม (Data Provenance & Ethics)

- ข้อมูลสินค้า รหัส SKU ยอดคงเหลือ ประวัติการรับเข้า-เบิกออก และบัญชีผู้ใช้งานทั้งหมดที่ใช้ทดสอบร่วมกับแอปพลิเคชันนี้ เป็น **ข้อมูลจำลองที่สร้างขึ้นเองทั้งหมด (100% Synthetic Sample Data)** จากสคริปต์ฐานข้อมูลของโปรเจกต์ `stock-in-out-web` เพื่อวัตถุประสงค์ในการศึกษาและสาธิตการทำงานของซอฟต์แวร์เท่านั้น
- ไม่มีการเก็บหรือใช้ข้อมูลส่วนบุคคล (Personal Data) ข้อมูลธุรกิจจริง หรือทรัพย์สินทางปัญญาของบุคคลหรือองค์กรอื่น สอดคล้องตามหลักจริยธรรมทางวิศวกรรมคอมพิวเตอร์และกฎหมายที่เกี่ยวข้อง

---

## สัญญาอนุญาต (License)

โปรเจกต์นี้เผยแพร่ภายใต้สัญญาอนุญาต **MIT License** เพื่อการศึกษาและพัฒนาพอร์ตโฟลิโอ