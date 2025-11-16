# USB Camera to RTSP/HLS using MediaMTX

โปรเจกต์นี้เป็นหน้าเว็บทดสอบสำหรับการส่งสตรีมวิดีโอจากกล้อง Webcam/USB บนเครื่องคอมพิวเตอร์ไปยังเซิร์ฟเวอร์ MediaMTX โดยใช้โปรโตคอล WHIP (WebRTC-HTTP Ingestion Protocol) และแสดงผลสตรีมที่แปลงเป็น HLS (HTTP Live Streaming) กลับมาบนหน้าเว็บเดียวกัน

## ✨ คุณสมบัติ (Features)

- **เลือกอุปกรณ์:** สามารถเลือกกล้องที่ต้องการใช้งานจากรายการกล้องทั้งหมดที่เชื่อมต่อกับคอมพิวเตอร์
- **ตรวจสอบโหมดที่รองรับ:** ตรวจสอบและแสดงรายการความละเอียด (Resolution) และอัตราเฟรม (FPS) ที่กล้องนั้นๆ รองรับโดยอัตโนมัติ
- **ส่งสตรีมด้วย WHIP:** ใช้ WebRTC เพื่อส่งสตรีมวิดีโอไปยัง MediaMTX ผ่านโปรโตคอล WHIP ซึ่งมีความหน่วงต่ำ (Low Latency)
- **แสดงผลด้วย HLS:** เล่นสตรีมวิดีโอที่ถูกแปลงโดย MediaMTX ในรูปแบบ HLS กลับมาบนหน้าเว็บทันที
- **UI ที่ใช้งานง่าย:** มี User Interface สำหรับควบคุมการเริ่มและหยุดสตรีม

## ⚙️ สิ่งที่ต้องมี (Prerequisites)

1.  **MediaMTX Server:** ต้องมีเซิร์ฟเวอร์ MediaMTX ทำงานอยู่ โปรเจกต์นี้ถูกตั้งค่าให้เชื่อมต่อไปยัง `localhost` แต่สามารถแก้ไขได้
2.  **Web Browser:** เว็บเบราว์เซอร์รุ่นใหม่ที่รองรับ WebRTC และ `navigator.mediaDevices.getUserMedia` (เช่น Google Chrome, Mozilla Firefox, Microsoft Edge)
3.  **Webcam:** กล้อง Webcam หรือ USB Camera ที่เชื่อมต่อกับคอมพิวเตอร์

## 🚀 การติดตั้งและใช้งาน (Setup & Usage)

### 1. รัน MediaMTX Server

โปรเจกต์นี้ได้รวม MediaMTX server มาให้แล้วในโฟลเดอร์ `mediamtx_simple_rtsp`

1.  เปิด Terminal หรือ Command Prompt
2.  เข้าไปยังโฟลเดอร์ `mediamtx_simple_rtsp`:
    ```bash
    cd mediamtx_simple_rtsp
    ```
3.  รัน MediaMTX server (ไฟล์ executable อยู่ในโฟลเดอร์นี้):
    ```bash
    # สำหรับ Linux หรือ macOS
    ./mediamtx
    
    # สำหรับ Windows
    .\mediamtx.exe
    ```
    เซิร์ฟเวอร์จะเริ่มทำงานโดยใช้ไฟล์คอนฟิก `mediamtx.yml` ซึ่งตั้งค่า port ที่จำเป็นไว้แล้ว:
    - `8554`: RTSP (TCP)
    - `8888`: HLS (HTTP)
    - `8889`: WebRTC/WHIP (HTTP)

### การใช้งาน HTTPS (แนะนำ)

เบราว์เซอร์ส่วนใหญ่ต้องการ Secure Context (HTTPS) เพื่อให้ฟีเจอร์ `getUserMedia` (การเข้าถึงกล้อง) ทำงานได้อย่างเสถียร การรัน Web Server และ MediaMTX ผ่าน HTTPS จึงเป็นวิธีที่แนะนำ

**1. สร้าง Certificate และ Key**

เราจะใช้ `openssl` เพื่อสร้าง Self-signed certificate สำหรับ `localhost`

> **Note:** หากคุณใช้ Windows และยังไม่มี `openssl`, สามารถติดตั้งได้ผ่าน Git for Windows (ซึ่งจะมาพร้อมกับ Git Bash) หรือติดตั้งผ่าน WSL

เปิด Terminal แล้วรันคำสั่งต่อไปนี้ในโฟลเดอร์หลักของโปรเจกต์:
```bash
openssl req -x509 -newkey rsa:2048 -keyout service.key -out service.crt -sha256 -days 365 -nodes -subj "/CN=localhost"
```
คุณจะได้ไฟล์ `service.key` และ `service.crt` มา

**2. แก้ไขไฟล์ `mediamtx.yml`**

ย้ายไฟล์ `service.key` และ `service.crt` ที่สร้างเสร็จแล้วเข้าไปในโฟลเดอร์ `mediamtx_simple_rtsp/` จากนั้นเปิดไฟล์ `mediamtx_simple_rtsp/mediamtx.yml` และแก้ไขในส่วน `webrtc:` เพื่อเปิดใช้งาน HTTPS สำหรับ WHIP:

```yaml
# ในไฟล์ mediamtx.yml
webrtc:
  # ... (การตั้งค่าอื่นๆ อาจมีอยู่)
  httpPort: 8889
  serverKey: service.key  # <--- เพิ่มบรรทัดนี้
  serverCert: service.crt # <--- เพิ่มบรรทัดนี้
```

**3. แก้ไข `local_test.html`**

เปลี่ยนโปรโตคอลและพอร์ตในไฟล์ `local_test.html` ให้เป็น HTTPS:
```javascript
const WHIP_PUBLISH_URL = `https://localhost:8889/mystream/whip`; // ใช้ https
```

### 2. เปิดไฟล์ `local_test.html`

เนื่องจากเบราว์เซอร์มีนโยบายความปลอดภัยที่เข้มงวดเกี่ยวกับการเข้าถึงกล้อง (`getUserMedia`) ผ่าน `file:///` protocol คุณจึงไม่สามารถดับเบิลคลิกเพื่อเปิดไฟล์ได้โดยตรง **คุณจำเป็นต้องเปิดไฟล์ผ่าน Web Server**

**วิธีที่ 1: ใช้ Live Server Extension (สำหรับ VS Code)**

1.  ติดตั้ง Extension ชื่อ **Live Server** ใน Visual Studio Code
2.  เปิดโปรเจกต์ใน VS Code
3.  คลิกขวาที่ไฟล์ `local_test.html` แล้วเลือก `Open with Live Server`

**วิธีที่ 2: ใช้ Python Web Server (ไม่ต้องติดตั้งอะไรเพิ่มถ้ามี Python)**

1.  เปิด Terminal หรือ Command Prompt ในโฟลเดอร์ของโปรเจกต์
2.  รันคำสั่ง:
    ```bash
    # สำหรับ Python 3
    python -m http.server

    # หรือสำหรับ Python 2
    python -m SimpleHTTPServer
    ```
3.  เปิดเบราว์เซอร์แล้วเข้าไปที่ `http://localhost:8000/local_test.html`

### 3. เริ่มการสตรีม

1.  เมื่อเปิดหน้าเว็บขึ้นมา เบราว์เซอร์จะขอ **อนุญาตเข้าถึงกล้อง** (Camera Permission) กรุณากด "Allow"
2.  **เลือกกล้อง (Select a camera):** จากเมนู Dropdown
3.  **เลือกความละเอียด (Resolution):** ระบบจะค้นหาความละเอียดและ FPS ที่กล้องรองรับโดยอัตโนมัติ
4.  **เลือก FPS:** เลือก Frame Rate ที่ต้องการ
5.  คลิกปุ่ม **🚀 Start WHIP & HLS Preview**

ระบบจะเริ่มส่งสตรีมจากกล้องของคุณไปยัง MediaMTX และหลังจากนั้นประมาณ 3-5 วินาที วิดีโอสตรีมแบบ HLS จะปรากฏขึ้นในหน้าจอ

### ตัวอย่างการติดตั้งบน Ubuntu 24.04 LTS

ขั้นตอนต่อไปนี้เป็นตัวอย่างการรันโปรเจกต์ทั้งหมดบน Ubuntu 24.04 LTS ซึ่งมี Python 3 ติดตั้งมาเป็นค่าเริ่มต้น

1.  **เปิด Terminal แรกเพื่อรัน MediaMTX:**
    ```bash
    # เข้าไปที่โฟลเดอร์โปรเจกต์
    cd /path/to/your/project/

    # เข้าไปที่โฟลเดอร์ mediamtx และรันเซิร์ฟเวอร์
    cd mediamtx_simple_rtsp/
    ./mediamtx
    ```
    > **Note:** ปล่อยให้ Terminal นี้ทำงานค้างไว้

2.  **เปิด Terminal ที่สองเพื่อรัน Web Server:**
    ```bash
    # เปิด Terminal ใหม่ และเข้าไปที่โฟลเดอร์โปรเจกต์
    cd /path/to/your/project/

    # รัน Web server ด้วย Python 3
    python3 -m http.server
    ```
    > **Note:** ปล่อยให้ Terminal นี้ทำงานค้างไว้เช่นกัน

3.  **เปิดเบราว์เซอร์และทดสอบ:**
    - เปิดเว็บเบราว์เซอร์ (เช่น Firefox หรือ Google Chrome)
    - ไปที่ URL: `http://localhost:8000/local_test.html`
    - ทำตามขั้นตอนในหัวข้อ "3. เริ่มการสตรีม" ด้านบนเพื่อเริ่มใช้งาน

## 🔧 การปรับแต่ง (Configuration)

หาก MediaMTX server ของคุณไม่ได้รันอยู่ที่ `localhost` คุณสามารถแก้ไขค่า Host ได้ที่ส่วนบนของ `<script>` tag ในไฟล์ `local_test.html`

```javascript
// --- Configuration ---
const API_HOST = 'localhost'; // <-- แก้ไข IP Address หรือ Hostname ของเซิร์ฟเวอร์
const HLS_PREVIEW_URL = `http://${API_HOST}:8888/mystream/index.m3u8`;
// WHIP_PUBLISH_URL สำหรับ HTTP (หากไม่ได้ใช้ HTTPS)
// const WHIP_PUBLISH_URL = `http://${API_HOST}:8889/mystream/whip`;
// WHIP_PUBLISH_URL สำหรับ HTTPS (แนะนำ)
const WHIP_PUBLISH_URL = `https://localhost:8889/mystream/whip`;
```

## ⚠️ หมายเหตุ

- **Codec:** สคริปต์นี้มีการพยายามบังคับให้ใช้ codec H.264 เพื่อความเข้ากันได้สูงสุดกับอุปกรณ์และเบราว์เซอร์ต่างๆ
- **Latency:** HLS เป็นโปรโตคอลที่โดยธรรมชาติแล้วจะมีความหน่วง (delay) อยู่บ้าง (ประมาณ 5-15 วินาที) ถึงแม้จะเปิด `lowLatencyMode` แล้วก็ตาม หากต้องการความหน่วงที่ต่ำกว่านี้มาก ควรพิจารณาการเล่นกลับด้วย WebRTC (WHEP) แทน HLS
