# README — LAB2.3: BRUSHLESS DC MOTOR (BLDC) DATASET
**รายวิชา:** FRA271 Robotic Actuators | มหาวิทยาลัยเทคโนโลยีพระจอมเกล้าธนบุรี (FIBO)  
**โฟลเดอร์สำหรับ Google Drive:** `LAB2.3/` หรือชุดข้อมูล Brushless DC Motor

---

## 1. ข้อมูลฮาร์ดแวร์และเครื่องมือวัด (Hardware Setup Constants)
- **รุ่นมอเตอร์:** A2212 13T 1000KV Brushless Outrunner Motor
- **จำนวนคู่ขั้วแม่เหล็ก ($p$):** 7 คู่ขั้ว (Pole Pairs) หรือแม่เหล็ก 14 ขั้วรอบกระดองโรเตอร์
- **บอร์ดขับและควบคุม:** STMicroelectronics X-NUCLEO-IHM08M1 ประกบ STM32 Nucleo
- **รูปแบบการควบคุม:** 6-Step Commutation (120-degree Commutation), Sensorless Back-EMF Sensing
- **ความถี่สวิตชิ่ง PWM:** $70\text{ kHz}$ (คาบเวลา $T_{\text{PWM}} = 14.29\,\mu\text{s}$, Duty Cycle $\approx 22-25\%$)
- **เครื่องมือวัด:** Digital Storage Oscilloscope 4-Channel MICSIG (วัดแรงดันขั้วเฟสมอเตอร์ CH1, CH2, CH3)

---

## 2. พจนานุกรมรูปภาพ Oscilloscope ทั้ง 25 รูป (Image Dictionary)

### 2.1 ชุดวัดความถี่ BEMF เทียบความเร็วรอบ (15 ไฟล์):
วัด Delta X (คาบเวลาไฟฟ้า $T_e$) และความถี่ไฟฟ้า $f_e = 1/T_e$ ทำซ้ำ 3 รอบ (T1, T2, T3) ใน 5 ระดับความเร็ว:
- `1500T1.png`, `1500T2.png`, `1500T3.png` : เป้าหมาย 1500 RPM ($f_e \approx 173.6–183.2\text{ Hz} \to 1488.0–1570.3\text{ RPM}$)
- `2000T1.png`, `2000T2.png`, `2000T3.png` : เป้าหมาย 2000 RPM ($f_e \approx 230.4–234.7\text{ Hz} \to 1974.9–2011.7\text{ RPM}$)
- `3000T1.png`, `3000T2.png`, `3000T3.png` : เป้าหมาย 3000 RPM ($f_e \approx 335.6–349.7\text{ Hz} \to 2876.6–2997.4\text{ RPM}$)
- `4000T1.png`, `4000T2.png`, `4000T3.png` : เป้าหมาย 4000 RPM ($f_e \approx 463.0–480.8\text{ Hz} \to 3968.6–4121.1\text{ RPM}$)
- `5000T1.png`, `5000T2.png`, `5000T3.png` : เป้าหมาย 5000 RPM ($f_e \approx 574.7–581.4\text{ Hz} \to 4926.0–4983.4\text{ RPM}$)
*สูตรคำนวณ:* $\text{RPM} = \frac{60 \times f_e}{7}$

### 2.2 ชุดวิเคราะห์ลักษณะสัญญาณ Trapezoidal BEMF และ Non-Ideality (3 ไฟล์):
- `1A.png` : รูปคลื่น 3 เฟสครบวงจร แสดง 3 สภาวะการทำงาน: Conducting (สลับขับบวก-ลบ), Floating (ช่วงเปิดวงจร), และ Commutation
- `1B.png` : ซูมวัดช่วง Floating (Back-EMF Slope) กว้าง $\Delta X = 460\,\mu\text{s}$ (ตรงกับ $60^\circ$ ทางไฟฟ้า) พร้อมจุดตัด Zero Crossing
- `1C.png` : ซูมระดับไมโครวินาที แสดงความถี่ PWM สวิตชิ่ง $70\text{ kHz}$ ($T = 14.29\,\mu\text{s}$) และ Inductive Flyback Spikes ขณะเปลี่ยนสเต็ป

### 2.3 ชุดวัดมุมต่างเฟส Phase Shift 120 องศา (3 ไฟล์):
- `2A.png` : วัดคาบเวลาไฟฟ้าเต็มรอบ $T = 2.830\text{ ms}$ ($f_e = 353.4\text{ Hz}$ ที่ความเร็ว $\approx 3029\text{ RPM}$)
- `2B.png` : วัดช่วงต่างเวลาระหว่าง CH1 $\to$ CH2 ได้ $\Delta t_1 = 960\,\mu\text{s} \to \mathbf{\theta_1 = 122.12^\circ}$
- `2C.png` : วัดช่วงต่างเวลาระหว่าง CH2 $\to$ CH3 ได้ $\Delta t_2 = 940\,\mu\text{s} \to \mathbf{\theta_2 = 119.58^\circ}$

### 2.4 ชุดวิเคราะห์ลำดับเฟสตามทิศทางการหมุน (2 ไฟล์):
- `3A.png` : ทิศทางหมุนตามเข็มนาฬิกา (CW) $\to$ ลำดับสัญญาณขึ้นนำหน้าเรียงเป็น $\text{CH1} \to \text{CH2} \to \text{CH3}$ ($U \to V \to W$)
- `3B.png` : ทิศทางหมุนทวนเข็มนาฬิกา (CCW) $\to$ ลำดับสัญญาณสลับทิศทางเป็น $\text{CH1} \to \text{CH3} \to \text{CH2}$ ($U \to W \to V$)

### 2.5 ไฟล์ภาพประกอบการตั้งค่าเพิ่มเติม (2 ไฟล์):
- `PRE2.png` : ภาพหน้าจอการตั้งค่า Parameter บนโปรแกรม GUI ก่อนเริ่มการทดลอง
- `3000RPM(1).png` : ภาพวัดรูปคลื่นย่อยช่วงทดสอบ 3000 RPM

---

## 3. ตารางดัชนีจับคู่ไฟล์กับรูปภาพและเกณฑ์คะแนน (Criteria Mapping)
| เกณฑ์คะแนน (Criteria) | หัวข้อเนื้อหา | ไฟล์รูปที่สอดคล้อง | ไฟล์ภาพต้นฉบับ Scope ที่ใช้ |
| :--- | :--- | :--- | :--- |
| **Criteria 1, 7** | การวัดมุมต่างเฟส Phase Shift $120^\circ$ | `Fig3_3_BLDC_PhaseShift_120deg.png` | `2A.png`, `2B.png`, `2C.png` |
| **Criteria 5, 9, 10, 12** | ความเป็นเชิงเส้นของความเร็วรอบเทียบความถี่ | `Fig3_1_BLDC_Speed_Linearity.png` | `1500T1.png` ถึง `5000T3.png` |
| **Criteria 6** | ลักษณะรูปคลื่น Trapezoidal & Zero Crossing | ภาพสัญญาณในเล่ม | `1A.png`, `1B.png` |
| **Criteria 8** | ลำดับการสลับเฟสและทิศทางหมุน CW / CCW | ภาพสัญญาณในเล่ม | `3A.png`, `3B.png` |
| **Criteria 9, 10, 12** | การวิเคราะห์ Trial Error และความคลาดเคลื่อน | `Fig3_2_BLDC_Trial_Error.png` | `1500T1.png` ถึง `5000T3.png` |
| **Criteria 11** | การวิเคราะห์ Noise สวิตชิ่ง PWM $70\text{ kHz}$ | ภาพสัญญาณในเล่ม | `1C.png` |
