# DIGCAM 數位相機壓縮

我們用同一張影像測試兩種加速方式。Part 1 在 RISC-V 加入一條乘加指令，Part 2 把影像校正和 DCT 交給 FPGA。最後都用老師的 `uat_out.txt` 比對 16,384 筆輸出。

## 分工

| 組員 | 負責內容 |
| --- | --- |
| JackyHongLC | [Part 1](Part1/)　程式效能分析、dct2 指令、Spike、QEMU 和 T-Core |
| edwardyao0324 | [Part 2](Part2/)　PYNQ-Z2 的 ARM 程式、SD 卡讀寫、FPGA 加速和實板測試 |

## 先看結果

- Spike 加入 dct2 後，壓縮段比最佳化的 C 版少執行 18.37% 的指令。
- PYNQ-Z2 開啟 `-O2` 後，ARM 每張花 32.439 ms，八路硬體版花 23.622 ms。包含讀寫共加速 1.37 倍。

在專案根目錄用 Python 3 就能檢查已附的測試結果。

```sh
python check_results.py
```

## 怎麼跑

**Part 1**　在 Windows 安裝 MinGW GCC 和 Python 3，於 PowerShell 執行 `powershell -NoProfile -ExecutionPolicy Bypass -File .\Part1\windows.ps1`。原版和最佳化版都會印出 `PASS 16384`。模擬器和 T-Core 步驟放在 [Part 1 說明](Part1/README.md)。

**Part 2**　在 PYNQ-Z2 的 Linux 進入 `Part2/ARM`，執行 `chmod +x build.sh test.sh` 和 `bash test.sh`，會依序測陣列輸入、SD 卡讀取和 SD 卡寫入。要跑硬體加速，將整個 `Part2/FPGA_80up/board` 放到板上，用 Jupyter 開啟 `DIGCAM.ipynb`。電路建置請看 [Vivado 說明](Part2/FPGA_80up/README.md)。

## 實作截圖

| [T-Core 燒錄](Part1/evidence/90-JTAG.png) | [壓縮結果](Part1/evidence/90-terminal.png) |
| --- | --- |
| ![Quartus](Part1/evidence/90-JTAG.png) | ![DIGCAM](Part1/evidence/90-terminal.png) |
| [ARM 三種測試](Part2/ARM/screenshots/1.png) | [Vivado 電路](Part2/FPGA_80up/電路設計.png) |
| ![ARM](Part2/ARM/screenshots/1.png) | ![Vivado](Part2/FPGA_80up/電路設計.png) |
