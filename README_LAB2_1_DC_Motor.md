# README — LAB2.1: BRUSHED DC MOTOR DATASET
**รายวิชา:** FRA271 Robotic Actuators | มหาวิทยาลัยเทคโนโลยีพระจอมเกล้าธนบุรี (FIBO)  
**โฟลเดอร์สำหรับ Google Drive:** `LAB2.1/` หรือชุดข้อมูล Brushed DC Motor

---

## 1. ข้อมูลฮาร์ดแวร์และค่าพารามิเตอร์จากการวัดจริง (Hardware Setup Constants)
- **แรงดันไฟเลี้ยงระบบ ($V_s$):** $11.95\text{ V}$ (วัดที่ขั้วขันสาย `POWER` ของบอร์ดไดรเวอร์ MD20A)
- **ความต้านทานขดลวดอาร์มาเจอร์ ($R_a$):** $7.15 \pm 2.92\,\Omega$ (วัด 4 มุมเพลา: $5.8, 4.6, 11.3, 6.9\,\Omega$)
- **ความต้านทานสายวัดมัลติมิเตอร์ ($R_{\text{lead}}$):** $0.0\,\Omega$
- **ความยาวแขนวัดแรงบิด ($r$):** $120\text{ mm} = 0.12\text{ m}$ (จากกึ่งกลางเพลามอเตอร์ถึงจุดกดบน Load Cell)
- **ความต้านทานปรับ Gain โหลดเซลล์ ($R_5$):** $100.6\,\Omega$ (ล็อกค่าคงที่ตลอดการทดลอง)
- **สมการสอบเทียบโหลดเซลล์ (Calibration Curve):**
  $$\text{Slope} = 361.14\text{ ADC counts/kg},\quad \text{Offset} = 197.36\text{ ADC counts}\quad (R^2 = 0.99962)$$
- **พารามิเตอร์เซ็นเซอร์กระแส WCS1800 (PA1):**
  - ร้อยสาย 1 รอบ, ไฟเลี้ยง $3.3\text{ V}$
  - Baseline กระแสศูนย์ = $2705.58\text{ ADC counts}$ ($2.180\text{ V}$)
  - Sensitivity = $43.56\text{ mV/A}$ (Scale = $54.05\text{ ADC counts/A}$)

---

## 2. โครงสร้างข้อมูลในไฟล์ .mat (Signal Mapping)
ทุกไฟล์ถูกบันทึกผ่าน Simulink Data Inspector (`out.logsout`) มีโครงสร้างภายใน 4 ช่องสัญญาณ:
1. `Current (PA1)` : สัญญาณดิบ ADC เซ็นเซอร์กระแส WCS1800 (12-bit, 0–4095)
2. `Load Cell (PA0)` : สัญญาณดิบ ADC จากวงจรขยายโหลดเซลล์ INA125 (12-bit, 0–4095)
3. `Motor Angular Velocity` : สัญญาณความเร็วรอบเชิงมุมจากชุด Encoder (rad/s)
4. `PWM Range (echo)` : สัญญาณค่าคำสั่ง PWM (-65535 ถึง +65535)

---

## 3. รายการไฟล์ข้อมูลทั้งหมด 90 ไฟล์ (File Dictionary)

### 3.1 ชุดสอบเทียบโหลดเซลล์ (33 ไฟล์): `L21_LC_<mass>g_T<1..3>.mat`
- บันทึกค่านิ่ง 5 วินาที ที่ 11 ระดับมวล:
  - `L21_LC_0g_T1..T3.mat` (0 g)
  - `L21_LC_971g_T1..T3.mat` (971 g)
  - `L21_LC_1990g_T1..T3.mat` (1990 g)
  - `L21_LC_2981g_T1..T3.mat` (2981 g)
  - `L21_LC_3979g_T1..T3.mat` (3979 g)
  - `L21_LC_4982g_T1..T3.mat` (4982 g)
  - `L21_LC_5977g_T1..T3.mat` (5977 g)
  - `L21_LC_6915g_T1..T3.mat` (6915 g)
  - `L21_LC_7900g_T1..T3.mat` (7900 g)
  - `L21_LC_8928g_T1..T3.mat` (8928 g)
  - `L21_LC_9878g_T1..T3.mat` (9878 g)
- **วัตถุประสงค์:** สร้างกราฟ Load Cell Calibration และหาสมการ Signal Conditioning

### 3.2 ชุดกวาด Duty Cycle 5 ความถี่ (15 ไฟล์): `L21_PWM_<Freq>Hz_T<1..3>.mat`
- กวาด Duty Cycle 0% ถึง 100% บันไดละ 5 วินาที:
  - `L21_PWM_100Hz_T1..T3.mat` (100 Hz)
  - `L21_PWM_500Hz_T1..T3.mat` (500 Hz)
  - `L21_PWM_1000Hz_T1..T3.mat` (1000 Hz)
  - `L21_PWM_5000Hz_T1..T3.mat` (5000 Hz)
  - `L21_PWM_10000Hz_T1..T3.mat` (10000 Hz)
- **วัตถุประสงค์:** ศึกษาผลของความถี่สวิตชิ่งต่อ Speed, Current Ripple, Deadzone, และ Efficiency

### 3.3 ชุดหมุนเดินตัวเปล่า (3 ไฟล์): `L21_NoLoad_T<1..3>.mat`
- หมุนที่ 100% Duty แบบไม่มีโหลด 10 วินาที
- **วัตถุประสงค์:** หาค่าความเร็วรอบสูงสุด ($\omega_0 = 226.88\text{ rad/s}$) และกระแสหมุนเปล่า ($I_0 = 0.991\text{ A}$)

### 3.4 ชุดวิเคราะห์สเปกตรัมความถี่ FFT (6 ไฟล์): `L21_FFT_<Duty>_T<1..3>.mat`
- หมุนคงที่ 10 วินาที เพื่อดูความถี่สัญญาณรบกวน:
  - `L21_FFT_50_T1..T3.mat` (50% Duty)
  - `L21_FFT_80_T1..T3.mat` (80% Duty)
- **วัตถุประสงค์:** หา Noise Peak (16.0 Hz และ 28.0 Hz) และออกแบบ Low-Pass Filter ($f_c = 5\text{ Hz}$)

### 3.5 ชุดทดสอบโหมดขับเคลื่อน H-Bridge (3 ไฟล์): `L21_LAP_10000Hz_T<1..3>.mat`
- ขับแบบ Locked Anti-Phase (LAP) ที่ 10 kHz
- **วัตถุประสงค์:** นำไปเปรียบเทียบกับ Sign-Magnitude ในแง่การตอบสนอง 4-Quadrant และ Current Ripple ขณะรอบต่ำ

### 3.6 ชุดทดสอบแรงบิดล็อกแกน Stall Test (30 ไฟล์): `L21_Stall_<Duty>_T<1..3>.mat`
- ล็อกแกนเพลาให้แขนกดลงบนโหลดเซลล์ แล้วป้อน Duty เป็นช่วงสั้นๆ 3 วินาที (10% ถึง 100%):
  - `L21_Stall_10_T1..T3.mat` ถึง `L21_Stall_100_T1..T3.mat`
- **วัตถุประสงค์:** หาค่าคงที่แรงบิด $K_t = 0.01188\text{ N}\cdot\text{m/A}$, Stall Torque สูงสุด $0.0895\text{ N}\cdot\text{m}$, และพล็อต Motor Characteristics Curve

---

## 4. ตารางดัชนีจับคู่ไฟล์กับรูปภาพและเกณฑ์คะแนน (Criteria Mapping)
| เกณฑ์คะแนน (Criteria) | หัวข้อเนื้อหา | ไฟล์รูปที่สอดคล้อง | ไฟล์ข้อมูลที่ใช้ |
| :--- | :--- | :--- | :--- |
| **Criteria 2, 4, 5, 19** | Motor Characteristics Curve | `Fig1_4_Motor_Characteristics_12V.png` | `L21_Stall_*`, `L21_NoLoad_*` |
| **Criteria 3, 7, 19** | Stall Torque & Torque Constant $K_t$ | `Fig1_3_StallTorque_and_Kt.png` | `L21_Stall_10` ถึง `_100` |
| **Criteria 6** | Speed vs Torque หลากหลาย Duty | `Fig1_5_Speed_Torque_MultiPWM.png` | `L21_Stall_*`, `L21_PWM_10000Hz` |
| **Criteria 8, 9** | ผลของ PWM Frequency ต่อความเร็ว | `Fig1_6_PWM_Freq_Duty_Speed.png` | `L21_PWM_*Hz_T*` |
| **Criteria 10** | ผลของ PWM Frequency ต่อกระแส | `Fig1_7_PWM_Freq_Duty_Current.png` | `L21_PWM_*Hz_T*` |
| **Criteria 11** | ผลของ PWM Frequency ต่อประสิทธิภาพ | `Fig1_8_PWM_Freq_Duty_Efficiency.png` | `L21_PWM_*Hz_T*` |
| **Criteria 12, 19** | Signal Conditioning โหลดเซลล์ | `Fig1_1_LoadCell_Calibration.png` | `L21_LC_*g_T*` |
| **Criteria 12** | Signal Conditioning เซ็นเซอร์กระแส | `Fig1_2_Signal_Conditioning_Current.png` | `L21_Stall_100_T1.mat` |
| **Criteria 13, 14, 15** | Sign-Magnitude vs Locked Anti-Phase | `Fig1_12_SignMag_vs_LAP.png` | `L21_LAP_*` vs `L21_PWM_10000Hz`|
| **Criteria 16, 17, 18** | วิเคราะห์ Noise FFT & ออกแบบ LPF | `Fig1_9`, `Fig1_10`, `Fig1_11` | `L21_FFT_*`, `L21_PWM_*` |
