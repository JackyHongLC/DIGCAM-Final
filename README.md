# DIGCAM 數位相機壓縮

## 電路專案

在 GitHub 選 **Code → Download ZIP**，完整解壓後保留資料夾結構。以下路徑從專案根目錄開始。

| 開發板 | 專案檔 | 開啟方式 |
| --- | --- | --- |
| [T-Core／E203](Part1/TCore20/) | [`Part1/TCore20/T_CORE.qpf`](Part1/TCore20/T_CORE.qpf) | Quartus Prime 18.1 → File → Open Project，選取 `T_CORE.qpf`。在 Project Navigator 展開 `T_CORE`。 |
| [PYNQ-Z2](Part2/FPGA_80up/) | [`Part2/FPGA_80up/prj/cam.xpr`](Part2/FPGA_80up/prj/cam.xpr) | Vivado 2020.2 → Open Project，選取 `cam.xpr`，再按 Open Block Design 查看 [`digcam.bd`](Part2/FPGA_80up/prj/cam.srcs/sources_1/bd/digcam/digcam.bd)。 |

### Part 1　T-Core 自訂指令

| 檔案位置 | 用途與操作 |
| --- | --- |
| [`Part1/TCore20/T_CORE.v`](Part1/TCore20/T_CORE.v) | 頂層電路。專案設定 `T_CORE.qsf` 和時序限制 `T_CORE.sdc` 在同一層。 |
| [`Part1/TCore20/rtl/core/`](Part1/TCore20/rtl/core/) | [`e203_exu_decode.v`](Part1/TCore20/rtl/core/e203_exu_decode.v) 解碼 `dct2`，[`e203_exu_alu_dpath.v`](Part1/TCore20/rtl/core/e203_exu_alu_dpath.v) 執行乘加。 |
| [`Part1/TCore20/output_files/T_CORE.sof`](Part1/TCore20/output_files/T_CORE.sof) | 已編譯的 FPGA 設定檔。 |
| [`Part1/board.c`](Part1/board.c)、[`Part1/board.sh`](Part1/board.sh) | DIGCAM 韌體與編譯腳本。 |

#### FPGA 建置與程式下載流程

1. **編譯電路**　用 Quartus Prime 18.1 開啟 `Part1/TCore20/T_CORE.qpf`。專案主時脈已設為 20 MHz。選 **Processing → Start Compilation**，完成後檢查時序與資源使用量。
2. **燒錄 FPGA**　切到 MAX10 JTAG，在 Quartus Programmer 選 `T-Core [USB-1]`，確認元件為 `10M50DAF484`。載入 `output_files/T_CORE.sof`，勾選 **Program/Configure**，按 **Start**，確認顯示 [100% Successful](Part1/evidence/90-JTAG.png)。
3. **編譯與下載韌體**　在 Ubuntu 完成 [Part 1 環境設定與測試](Part1/README.md) 後，進入 `Part1` 執行 `bash board.sh`。切到 RISC-V JTAG，將裝置連到虛擬機，在 `~/digcam-build/sdk` 執行 `make upload PROGRAM=digcam`，將韌體寫入板上 Flash。
4. **驗證 UART**　依 Lab 4 第 55 頁，以 115200 bps 連線。例如 `sudo screen /dev/ttyUSB0 115200`，裝置名稱依實際埠號調整。重設開發板後，確認[終端輸出](Part1/evidence/90-terminal.png)為 `DIGCAM bytes=16384 mismatches=0`。

### Part 2　PYNQ-Z2 影像校正與 DCT

以下路徑位於 [`Part2/FPGA_80up/`](Part2/FPGA_80up/)。

| 檔案位置 | 用途與操作 |
| --- | --- |
| [`hw/ccdpp_dct.v`](Part2/FPGA_80up/hw/ccdpp_dct.v) | CCDPP 校正、單路與八路定點 DCT 電路。 |
| [`sim/tb_dct.sv`](Part2/FPGA_80up/sim/tb_dct.sv) | 在 Vivado 選 Run Simulation → Run Behavioral Simulation，比對 DCT 係數。 |
| [`hw/build.tcl`](Part2/FPGA_80up/hw/build.tcl) | 重建時先安裝 PYNQ-Z2 板卡檔，在 `FPGA_80up` 下新增空資料夾，進入後執行 `vivado -mode batch -source ../hw/build.tcl`。 |
| [`board/`](Part2/FPGA_80up/board/) | 將整個資料夾複製到板上，保留同一版的 `digcam.bit` 和 `digcam.hwh`。用 Jupyter 開啟 [`DIGCAM.ipynb`](Part2/FPGA_80up/board/DIGCAM.ipynb)，全部執行後按「開始實板測試」。 |

## 軟體測試

- **Windows**　安裝 MinGW GCC 和 Python 3，在根目錄用 PowerShell 執行 `powershell -NoProfile -ExecutionPolicy Bypass -File .\Part1\windows.ps1`，原版和最佳化版應各顯示 `PASS 16384`。
- **Ubuntu**　在課程 VM 的 [`Part1/`](Part1/README.md) 執行 `bash verify80.sh`，測試 Spike 和 QEMU。
- **PYNQ-Z2**　在板上的 [`Part2/ARM/`](Part2/ARM/) 執行 `chmod +x build.sh test.sh`，再執行 `bash test.sh`，測試陣列輸入、SD 卡讀取及寫入。
- **核對既有結果**　在根目錄執行 [`python check_results.py`](check_results.py)，將 11 份輸出逐一與 [`uat_out.txt`](uat_out.txt) 的 16,384 筆資料比對。測試影像為 [`image.txt`](image.txt)。

## 分工

| 組員 | 負責內容 |
| --- | --- |
| 姚廷華（edwardyao0324） | [Part 2](Part2/)　將程式移植到 PYNQ-Z2 的 ARM 處理器，實作 CCDPP 與 DCT 硬體加速，並與簡睿城共同測試 SD 卡讀寫。 |
| 簡睿城（[RLC-JACK](https://github.com/RLC-JACK)） | [Part 1](Part1/)　與劉信宏共同進行 Spike、QEMU 模擬驗證。<br>[Part 2](Part2/)　與姚廷華共同測試 SD 卡讀寫。 |
| 劉信宏（JackyHongLC） | [Part 1](Part1/)　使用 Profiler 分析程式效能並進行最佳化，設計 RISC-V 自訂指令 `dct2` 和 E203 硬體，並與簡睿城共同進行 Spike、QEMU 模擬驗證。 |

三位組員共同進行 T-Core FPGA 上板測試、驗證與分析實驗結果，並撰寫及整理書面報告。

## 測試結果

- Spike 加入 dct2 後，壓縮段比最佳化的 C 版少執行 18.37% 的指令。
- PYNQ-Z2 開啟 `-O2` 後，ARM 每張花 32.439 ms，八路硬體版花 23.622 ms。包含讀寫共加速 1.37 倍。

## 實作截圖

| [T-Core 燒錄](Part1/evidence/90-JTAG.png) | [壓縮結果](Part1/evidence/90-terminal.png) |
| --- | --- |
| ![Quartus](Part1/evidence/90-JTAG.png) | ![DIGCAM](Part1/evidence/90-terminal.png) |
| [ARM 三種測試](Part2/ARM/screenshots/1.png) | [Vivado 電路](Part2/FPGA_80up/電路設計.png) |
| ![ARM](Part2/ARM/screenshots/1.png) | ![Vivado](Part2/FPGA_80up/電路設計.png) |
