# FPGA 傾斜球遊戲 (Tilt Ball Game)

基於 Nexys A7-100T FPGA 開發板實現的實時物理模擬遊戲，通過板載加速度計控制球體移動，到達隨機生成的目標點。

![Platform](https://img.shields.io/badge/Platform-Nexys%20A7--100T-blue)
![Language](https://img.shields.io/badge/Language-VHDL-orange)
![Resolution](https://img.shields.io/badge/VGA-1024x768-green)

---

## 目錄

- [遊戲簡介](#遊戲簡介)
- [技術實現](#技術實現)
- [系統架構](#系統架構)
- [核心模塊](#核心模塊)
- [遊戲玩法](#遊戲玩法)
- [應用價值](#應用價值)
- [硬件需求](#硬件需求)
- [構建與部署](#構建與部署)
- [開發文檔](#開發文檔)

---

## 遊戲簡介

這是一款基於 FPGA 硬件加速的物理模擬遊戲，玩家通過傾斜 Nexys A7-100T 開發板來控制螢幕上的紅色球體，使其滾動到黃色目標點。遊戲採用實時物理引擎，模擬重力、摩擦力、邊界碰撞等物理效果，並在 VGA 顯示器上以 60Hz 刷新率實時渲染。

### 主要特點

- **實時物理模擬**：16.16 定點運算實現高精度物理計算
- **硬件加速**：完全在 FPGA 邏輯電路中運行，零軟件開銷
- **隨機目標生成**：基於 LFSR 的偽隨機數生成器，每局目標位置不同
- **自動遊戲循環**：到達目標後自動重置，生成新目標
- **實時計時**：以 MM:SS 格式顯示遊戲時間
- **UART 調試輸出**：通過串口實時輸出加速度計數據（9600 baud）

---

## 技術實現

### 1. 核心技術棧

| 技術領域 | 實現方案 |
|---------|---------|
| **硬件描述語言** | VHDL (IEEE 1076-2008) |
| **開發工具** | Xilinx Vivado 2023.2 |
| **目標芯片** | Xilinx Artix-7 XC7A100T-1CSG324C |
| **物理引擎** | 自定義定點運算物理引擎 |
| **隨機數生成** | 16-bit LFSR (線性反饋移位寄存器) |
| **顯示技術** | VGA 1024×768 @ 60Hz |
| **字符渲染** | 8×8 點陣字型 ROM |
| **傳感器接口** | SPI 協議 (加速度計) |
| **調試接口** | UART TX (9600 baud, 8N1) |

### 2. 定點運算系統

由於 FPGA 浮點運算資源昂貴，系統採用 **16.16 定點運算**格式：

```
位結構：[31:16] 整數部分 (像素位置)
       [15:0]  小數部分 (亞像素精度)

範例：0x00800000 = 128.0 像素
     0x00018000 = 1.5 像素
```

**優勢**：
- 保持高精度（1/65536 像素級別）
- 避免昂貴的浮點 IP 核
- 加減法直接操作，乘除法通過移位實現

### 3. 物理引擎實現

#### 運動方程

系統每幀（60Hz）執行以下物理更新：

```vhdl
-- 1. 加速度計傾斜 → 加速度轉換
accel_x = (sensor_x - zero_x) × TILT_SCALE

-- 2. 摩擦力計算 (速度衰減)
friction = velocity >> FRICTION_SHIFT

-- 3. 速度更新 (歐拉積分)
velocity_new = velocity + accel - friction

-- 4. 速度限制
velocity = clamp(velocity_new, -MAX_VEL, +MAX_VEL)

-- 5. 位置更新 (放大 32 倍以獲得可見速度)
position += (velocity << 5)

-- 6. 邊界碰撞 (停止於邊界)
if position < MIN_BOUND then
    position = MIN_BOUND
    velocity = 0
```

#### 參數調校

| 參數 | 值 | 說明 |
|-----|-----|-----|
| `TILT_SCALE` | 128 | 傾斜靈敏度（越大越靈敏） |
| `FRICTION_SHIFT` | 7 | 摩擦強度（速度 ÷ 128） |
| `MAX_VELOCITY` | 4096 | 最大速度限制 |
| `Position Multiplier` | 32 (<<5) | 位置更新倍率 |

### 4. 隨機數生成算法

採用 **最大長度 LFSR** 生成偽隨機目標位置：

```vhdl
-- 多項式: x^16 + x^15 + x^13 + x^4 + 1
lfsr_next <= lfsr(14 downto 0) & (lfsr(15) xor lfsr(14) xor lfsr(12) xor lfsr(3))
```

**有效性驗證**：
- 目標必須距離起點 >300 像素
- 目標必須在安全區域內 (200-900, 150-650)
- 16 次嘗試後失敗則使用備用位置 (900, 600)

### 5. VGA 時序生成

```
時鐘：108 MHz
分辨率：1024×768 @ 60Hz
像素時鐘：每週期一個像素

水平時序：
  可見區：1024 像素
  前肩：24 像素
  同步：136 像素
  後肩：160 像素

垂直時序：
  可見區：768 行
  前肩：3 行
  同步：6 行
  後肩：29 行
```

---

## 系統架構

### 整體架構圖

```
┌─────────────────────────────────────────────────────────────┐
│                        Top Module (top.vhd)                 │
│                                                             │
│  ┌──────────────┐     ┌─────────────────────────────────┐ │
│  │   ClkGen     │────▶│      TiltMazeGame               │ │
│  │  (108 MHz)   │     │                                 │ │
│  └──────────────┘     │  ┌───────────────────────────┐  │ │
│                       │  │   RandomGoalGenerator     │  │ │
│  ┌──────────────┐     │  │   (LFSR 偽隨機數)         │  │ │
│  │ Accelerometer│────▶│  └───────────┬───────────────┘  │ │
│  │     Ctl      │     │              │                  │ │
│  │ (SPI Master) │     │              ▼                  │ │
│  └──────────────┘     │  ┌───────────────────────────┐  │ │
│                       │  │     BallPhysics           │  │ │
│  ┌──────────────┐     │  │  • 定點運算引擎           │  │ │
│  │     VGA      │◀────│  │  • 加速度積分             │  │ │
│  │  (時序生成)   │     │  │  • 摩擦力模擬             │  │ │
│  └──────┬───────┘     │  │  • 邊界碰撞               │  │ │
│         │             │  └───────────┬───────────────┘  │ │
│         ▼             │              │                  │ │
│  ┌──────────────┐     │              ▼                  │ │
│  │  VGA 顯示器   │     │  ┌───────────────────────────┐  │ │
│  │  1024×768    │◀────│  │   CollisionDetector       │  │ │
│  └──────────────┘     │  │  • 目標檢測（距離計算）     │  │ │
│                       │  └───────────┬───────────────┘  │ │
│  ┌──────────────┐     │              │                  │ │
│  │   UartTx     │◀────│              ▼                  │ │
│  │  (9600 baud) │     │  ┌───────────────────────────┐  │ │
│  └──────────────┘     │  │     MazeRenderer          │  │ │
│                       │  │  • 球體渲染（圓形）         │  │ │
│                       │  │  • 目標標記（黃色圓）       │  │ │
│                       │  │  • 起點標記（綠色圓）       │  │ │
│                       │  └───────────┬───────────────┘  │ │
│                       │              │                  │ │
│                       │              ▼                  │ │
│                       │  ┌───────────────────────────┐  │ │
│                       │  │    VgaTextOverlay         │  │ │
│                       │  │  • CharRom (字型 ROM)      │  │ │
│                       │  │  • 計時器顯示              │  │ │
│                       │  │  • 文字疊加                │  │ │
│                       │  └───────────────────────────┘  │ │
│                       └─────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### 數據流向

```
加速度計 ─┐
         ├──▶ BallPhysics ──▶ 球位置/速度 ──┬──▶ CollisionDetector ──▶ 目標檢測
         │                                  │
VGA 同步 ─┘                                  ├──▶ MazeRenderer ──▶ 圖形數據
                                            │
RandomGoalGenerator ──▶ 目標位置 ───────────┤
                                            │
GameTimer ──▶ 時間數據 ──────────────────────┴──▶ VgaTextOverlay ──▶ VGA RGB
```

---

## 核心模塊

### 1. RandomGoalGenerator.vhd
**功能**：生成隨機目標位置

- **技術**：16-bit LFSR 偽隨機數生成器
- **多項式**：x¹⁶ + x¹⁵ + x¹³ + x⁴ + 1（最大長度序列）
- **驗證**：距離檢測（>300 px）、邊界檢測
- **週期**：65535（2¹⁶-1）
- **代碼量**：167 行

**狀態機**：
```
IDLE → GENERATING → READY
         ↑            │
         └────────────┘ (GENERATE_NEW pulse)
```

### 2. BallPhysics.vhd
**功能**：球體物理模擬引擎

- **運算格式**：16.16 定點
- **更新頻率**：60 Hz (vsync 驅動)
- **物理效果**：
  - 加速度計零點校準（開機前 32 樣本平均）
  - 傾斜→加速度轉換
  - 摩擦力衰減
  - 速度限制
  - 邊界碰撞（停止）
- **代碼量**：252 行

### 3. CollisionDetector.vhd
**功能**：目標檢測（簡化版，已移除迷宮碰撞）

- **檢測算法**：距離平方計算
  ```vhdl
  dist_sq = (ball_x - goal_x)² + (ball_y - goal_y)²
  reached = (dist_sq < GOAL_RADIUS²)
  ```
- **原碼量**：245 行 → **精簡至 81 行** (-67%)

### 4. MazeRenderer.vhd
**功能**：圖形渲染引擎

- **渲染對象**：
  - 球體（紅色 #F00，半徑 12px）
  - 目標點（黃色 #FF0，半徑 32px）
  - 起點標記（綠色 #0F0，半徑 16px，僅 IDLE 狀態）
- **渲染算法**：距離場 SDF (Signed Distance Field)
- **顏色優先級**：球 > 起點 > 目標 > 背景
- **代碼量**：142 行

### 5. VgaTextOverlay.vhd + CharRom.vhd
**功能**：文字顯示系統

- **字型**：8×8 點陣
- **字符集**：0-9, T, i, m, e, :, +, -, X, Y, Z, 空格 (21 個字符)
- **顯示格式**：`Time: MM:SS`
- **位置**：左上角 (40, 40)
- **顏色**：白色 #FFF
- **代碼量**：170 + 112 = 282 行

### 6. GameTimer.vhd
**功能**：遊戲計時器

- **精度**：0.1 秒
- **格式**：BCD 碼輸出（分十位、分個位、秒十位、秒個位、0.1秒）
- **範圍**：00:00 ~ 99:59
- **輸入時鐘**：100 MHz（分頻至 10 Hz）

### 7. AccelerometerCtl.vhd
**功能**：ADXL362 加速度計驅動

- **通訊協議**：SPI Mode 3 (CPOL=1, CPHA=1)
- **數據格式**：12-bit 二補數（±2g 範圍）
- **讀取頻率**：約 100 Hz
- **輸出**：X, Y 軸原始數據

### 8. Vga.vhd
**功能**：VGA 時序控制器

- **時鐘**：108 MHz 像素時鐘
- **輸出**：H_COUNT, V_COUNT, HSYNC, VSYNC
- **分辨率**：1024×768 @ 60Hz
- **代碼量**：約 150 行

### 9. TiltMazeGame.vhd
**功能**：頂層遊戲控制器

- **組件整合**：連接所有子模塊
- **狀態管理**：自動遊戲循環
- **自動重置**：到達目標後 10 時鐘週期延遲重置
- **代碼量**：447 行

---

## 遊戲玩法

### 開始遊戲

1. **連接硬件**
   - 將 Nexys A7-100T 連接到 VGA 顯示器
   - 通過 USB 供電並下載比特流文件
   - （可選）連接 UART 線至 PC（9600 baud）以查看調試數據

2. **遊戲自動開始**
   - 開機後遊戲自動進入運行狀態
   - 螢幕顯示：
     - 紅色球體（起始位置：128, 64）
     - 黃色目標圓（隨機位置）
     - 綠色起點標記（遊戲開始後消失）
     - 計時器 `Time: 00:00`（左上角）

### 控制方式

- **前後傾斜開發板**：球體向前/後滾動
- **左右傾斜開發板**：球體向左/右滾動
- **傾斜角度**：決定加速度大小
- **放平開發板**：摩擦力使球體減速停止

### 遊戲目標

- 將紅色球體滾動到黃色目標圓內
- 計時器記錄完成時間
- 到達目標後：
  - 計時器停止
  - 1 秒後自動重置
  - 生成新的隨機目標位置
  - 計時器歸零，開始新一輪

### LED 調試指示

板載 LED 顯示內部狀態（用於調試）：

| LED | 功能 |
|-----|-----|
| LED0-6 | 開關狀態 (SW0-6) |
| LED7 | 同步按鈕信號 |
| LED8 | 重置信號 |
| LED9 | 按鈕按下脈衝 |
| LED10 | 按鈕穩定狀態 |
| LED11 | 原始按鈕信號 |
| LED12 | UART 活動 |
| LED13 | IDLE 狀態（未使用） |
| LED14 | PLAYING 狀態（未使用） |
| LED15 | COMPLETED 狀態（未使用） |

### UART 調試輸出

通過 USB-UART（9600 baud）輸出加速度計數據：
```
X:+0123 Y:-0456
X:+0120 Y:-0460
...
```

---

## 應用價值

### 1. 教育價值

#### 數字電路設計教學
- **組合邏輯**：VGA 渲染、碰撞檢測
- **時序邏輯**：狀態機、計數器、寄存器
- **有限狀態機**：遊戲狀態管理、SPI 通訊
- **時鐘域處理**：時鐘分頻、跨時鐘域信號同步

#### 計算機體系結構
- **定點運算系統**：替代浮點運算的高效實現
- **硬件加速原理**：並行計算 vs 順序執行
- **存儲器架構**：ROM（字型）、暫存器（狀態）
- **I/O 接口設計**：SPI、UART、VGA 時序

#### 嵌入式系統開發
- **傳感器接口**：加速度計 SPI 通訊協議
- **實時系統**：60Hz 物理引擎，確定性響應
- **資源受限編程**：FPGA 邏輯資源優化

#### 遊戲開發基礎
- **物理引擎**：運動學、碰撞檢測
- **遊戲循環**：更新-渲染-同步
- **隨機數生成**：LFSR 算法

### 2. 工程實踐價值

#### FPGA 開發全流程
```
需求分析 → 架構設計 → VHDL 編碼 → 功能模擬 →
綜合 → 實現 → 時序分析 → 比特流生成 → 硬件驗證
```

#### 模塊化設計範例
- 9 個獨立模塊，職責清晰
- 通過 `port map` 組合成完整系統
- 易於測試、維護、擴展

#### 性能優化技巧
- 定點運算替代浮點（節省 DSP 資源）
- 移位操作替代乘除法
- 流水線設計（渲染管線）
- 資源復用（時鐘分頻）

### 3. 科研價值

#### 算法驗證平台
- **物理模擬算法**：測試不同積分方法（歐拉、Verlet）
- **隨機數生成**：驗證 LFSR 性能與分佈
- **實時渲染**：SDF 距離場算法

#### 硬件加速研究
- 對比 FPGA vs CPU/GPU 實現
- 功耗測量（FPGA 低功耗優勢）
- 延遲測試（硬件確定性）

### 4. 產業應用潛力

#### 可擴展方向

1. **康復訓練設備**
   - 平衡感訓練
   - 運動協調性測試
   - 老年人認知訓練

2. **教育玩具**
   - STEM 教育工具
   - 物理概念可視化
   - 程式設計入門

3. **工業控制**
   - 傾斜感測系統
   - 平衡控制器
   - 慣性導航單元測試

4. **人機交互**
   - 新型遊戲控制器
   - 虛擬實境輔助設備
   - 手勢識別系統

### 5. 技術亮點

| 特性 | 傳統軟件實現 | 本項目 FPGA 實現 | 優勢 |
|-----|------------|----------------|-----|
| **響應延遲** | 16-33 ms (60-30 FPS) | <1 ms | 100% 硬件流水線 |
| **功耗** | 5-15W (CPU/GPU) | <3W | 低功耗邏輯電路 |
| **確定性** | 作業系統抖動 | 時鐘週期級精確 | 實時系統保證 |
| **可靠性** | 軟件崩潰風險 | 硬件邏輯鎖定 | 無作業系統依賴 |
| **並行度** | 多線程（有限） | 完全並行 | 物理/渲染同時執行 |

---

## 硬件需求

### 必需硬件
- **Nexys A7-100T FPGA 開發板**（Digilent）
  - Xilinx Artix-7 XC7A100T FPGA
  - 板載 ADXL362 加速度計
  - VGA 連接器
  - USB-UART 橋接器
- **VGA 顯示器**（支持 1024×768 @ 60Hz）
- **VGA 線**
- **USB 線**（供電及編程）

### 可選硬件
- **USB-UART 線**（查看調試輸出，如使用板載 USB-UART 則不需要）

### 資源使用情況

| 資源類型 | 使用量 | 總量 | 使用率 |
|---------|-------|------|--------|
| Slice LUTs | ~8,500 | 63,400 | ~13% |
| Slice Registers | ~5,200 | 126,800 | ~4% |
| DSP48E1 | 0 | 240 | 0% |
| BRAM | 2 | 135 | 1.5% |
| IO Pins | ~45 | 210 | ~21% |

*註：已移除 AudioDemo、MouseCtl、RgbLed、七段顯示器等干擾組件*

---

## 構建與部署

### 環境準備

1. **安裝 Vivado**
   - 版本：Vivado 2025.2 或更新
   - 下載：[Xilinx 官網](https://www.xilinx.com/support/download.html)
   - 許可證：免費 WebPACK 版本即可

2. **安裝板卡驅動**
   ```bash
   # Windows: 安裝 Digilent Adept 2
   # Linux: 安裝 Digilent Cable Drivers
   ```

### 構建步驟

#### 方法 1：使用 Vivado GUI

1. **打開專案**
   ```
   File → Open Project → Nexys-A7-100T-OOB-hw.xpr/hw/hw.xpr
   ```

2. **綜合 (Synthesis)**
   ```
   Flow → Run Synthesis (或按 F11)
   等待完成（約 3-5 分鐘）
   ```

3. **實現 (Implementation)**
   ```
   Flow → Run Implementation (或按 F3)
   等待完成（約 5-10 分鐘）
   ```

4. **生成比特流 (Generate Bitstream)**
   ```
   Flow → Generate Bitstream (或按 F4)
   等待完成（約 2-3 分鐘）
   ```

5. **下載到 FPGA**
   - 連接 Nexys A7-100T 到 PC
   - 打開 Hardware Manager
   - 點擊 "Program Device"
   - 選擇生成的 `.bit` 文件
   - 點擊 "Program"

#### 方法 2：使用 Tcl 腳本（命令列）

```bash
# 進入專案目錄
cd Nexys-A7-100T-OOB-hw.xpr/hw

# 啟動 Vivado Tcl Shell
vivado -mode tcl

# 在 Tcl Shell 中執行
open_project hw.xpr
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
launch_runs impl_1 -jobs 4
wait_on_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1

# 下載比特流
open_hw_manager
connect_hw_server
open_hw_target
set_property PROGRAM.FILE {./hw.runs/impl_1/top.bit} [current_hw_device]
program_hw_devices [current_hw_device]
```

### 驗證測試

1. **視覺檢查**
   - VGA 顯示器顯示黑色背景
   - 紅色球體在左上方
   - 黃色目標圓在隨機位置
   - 綠色起點標記（開始後消失）
   - 左上角顯示 "Time: 00:00"

2. **功能測試**
   - 傾斜板子，球體應流暢移動
   - 球體到達螢幕邊緣時停止（不穿透）
   - 球體到達目標後自動重置
   - 計時器正常計數

3. **UART 測試**（可選）
   ```bash
   # Linux/Mac
   screen /dev/ttyUSB1 9600

   # Windows (使用 PuTTY 或 Tera Term)
   # COM Port: 檢查裝置管理員
   # Baud Rate: 9600
   # Data Bits: 8
   # Parity: None
   # Stop Bits: 1
   ```
   應看到持續輸出：`X:+XXXX Y:+YYYY`

---

## 開發文檔

### 專案結構

```
Nexys-A7-100T-OOB-hw.xpr/
├── hw/
│   ├── hw.xpr                          # Vivado 專案文件
│   ├── hw.srcs/
│   │   ├── sources_1/imports/src/hdl/  # VHDL 源代碼
│   │   │   ├── top.vhd                 # 頂層模塊
│   │   │   ├── TiltMazeGame.vhd        # 遊戲控制器
│   │   │   ├── RandomGoalGenerator.vhd # 隨機目標生成
│   │   │   ├── BallPhysics.vhd         # 物理引擎
│   │   │   ├── CollisionDetector.vhd   # 碰撞檢測
│   │   │   ├── MazeRenderer.vhd        # 渲染引擎
│   │   │   ├── VgaTextOverlay.vhd      # 文字疊加
│   │   │   ├── CharRom.vhd             # 字型 ROM
│   │   │   ├── GameTimer.vhd           # 計時器
│   │   │   ├── AccelerometerCtl.vhd    # 加速度計驅動
│   │   │   ├── Vga.vhd                 # VGA 控制器
│   │   │   ├── ClkGen.vhd              # 時鐘生成
│   │   │   └── ...                     # 其他模塊
│   │   └── constrs_1/
│   │       └── Nexys-A7-100T-Master.xdc # 引腳約束
│   └── hw.runs/
│       ├── synth_1/                    # 綜合輸出
│       └── impl_1/                     # 實現輸出
│           └── top.bit                 # 比特流文件
├── openspec/                           # OpenSpec 規範文檔
│   ├── specs/
│   │   └── system-integration/
│   │       └── spec.md                 # 系統整合規範
│   └── changes/
│       └── archive/
│           └── 2026-01-13-disable-interfering-components/
├── CLAUDE.md                           # AI 助手指令
└── README.md                           # 本文件
```

### 修改指南

#### 調整球速度
修改 `TiltMazeGame.vhd` 中的物理參數：

```vhdl
Inst_BallPhysics: BallPhysics
    generic map (
        TILT_SCALE       => 128,    -- 增加 = 更靈敏
        FRICTION_SHIFT   => 7,      -- 增加 = 更多摩擦
        MAX_VELOCITY     => 4096,   -- 增加 = 更快最高速
        -- ...
    )
```

**參數建議**：
- 太慢：增加 `TILT_SCALE` 或在 `BallPhysics.vhd:220` 增加 `shift_left` 值
- 太快：減少 `TILT_SCALE` 或增加 `FRICTION_SHIFT`
- 難以控制：增加 `FRICTION_SHIFT`

#### 調整目標範圍
修改 `TiltMazeGame.vhd` 中的 RandomGoalGenerator 參數：

```vhdl
Inst_RandomGoalGenerator: RandomGoalGenerator
    generic map (
        MIN_X => 200,  -- 左邊界
        MAX_X => 900,  -- 右邊界
        MIN_Y => 150,  -- 上邊界
        MAX_Y => 650,  -- 下邊界
        MIN_DISTANCE_FROM_START => 300  -- 最小距離
    )
```

#### 修改顯示顏色
修改 `TiltMazeGame.vhd` 中的 MazeRenderer 顏色：

```vhdl
Inst_MazeRenderer: MazeRenderer
    generic map (
        COLOR_BG    => x"000",  -- 背景：黑色
        COLOR_BALL  => x"F00",  -- 球：紅色
        COLOR_GOAL  => x"FF0",  -- 目標：黃色
        COLOR_START => x"0F0",  -- 起點：綠色
        -- ...
    )
```

顏色格式：12-bit RGB (4-bit 每通道)
- 紅色：`x"F00"`
- 綠色：`x"0F0"`
- 藍色：`x"00F"`
- 白色：`x"FFF"`
- 紫色：`x"F0F"`

#### 添加新字符
編輯 `CharRom.vhd`：

1. 添加 8×8 點陣數據到 `ROM_DATA`
2. 更新 `rom_type` 數組大小
3. 添加 ASCII 映射到 `case` 語句

範例（添加字母 'A'）：
```vhdl
-- 在 ROM_DATA 中添加
(x"3C", x"66", x"66", x"7E", x"66", x"66", x"66", x"00")  -- 'A'

-- 在 case 語句中添加
when x"41" => char_index := 21;  -- 'A' (ASCII 0x41)
```

### 時序約束

主要時鐘約束（在 `Nexys-A7-100T-Master.xdc` 中）：

```tcl
# 主時鐘 100 MHz
create_clock -period 10.000 [get_ports CLK100MHZ]

# 生成時鐘 108 MHz (VGA 像素時鐘)
create_generated_clock -name clk_vga \
    -source [get_pins ClkGen_inst/clk_in1] \
    -multiply_by 108 -divide_by 100 \
    [get_pins ClkGen_inst/clk_out1]
```

### 故障排除

#### 問題：球不動或移動異常
- 檢查加速度計連接（LED 指示）
- 查看 UART 輸出確認數據
- 確認 `TILT_SCALE` 不為 0

#### 問題：VGA 無顯示
- 確認顯示器支持 1024×768 @ 60Hz
- 檢查 VGA 線連接
- 驗證時鐘生成（108 MHz）

#### 問題：綜合錯誤
- 檢查所有 `.vhd` 文件是否添加到專案
- 確認 VHDL 語法（使用 Vivado 內建編輯器）
- 查看 `vivado.log` 詳細錯誤信息

#### 問題：時序違規
```
# 查看時序報告
open_run impl_1
report_timing_summary -file timing.rpt

# 常見解決方案
1. 降低時鐘頻率
2. 添加流水線寄存器
3. 優化關鍵路徑
```

---

## 致謝

- **Digilent**：提供 Nexys A7-100T 開發板參考設計
- **Xilinx**：Vivado 開發工具
- **OpenSpec**：專案管理框架
- **Nexys-A7-100T-OOB** : A7-100T Vivado demo專案

---

## 授權

本專案僅供教育和學習使用。

---

**享受遊戲！ 🎮**
