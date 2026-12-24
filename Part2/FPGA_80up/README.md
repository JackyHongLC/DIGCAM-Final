# DIGCAM｜PYNQ-Z2 影像處理與 FPGA 加速

**主要結果（GCC `-O2`）**　八路 FPGA 將每張圖的處理時間從 **32.439 ms 降至 23.622 ms**，含檔案讀寫的整體加速為 **1.37 倍**。單看影像前處理（CCDPP）和離散餘弦轉換（DCT），加速為 **8.00 倍**。

本專案採用 Implementation 3。ARM 負責 SD 卡讀寫、控制、量化與驗證，FPGA 負責像素偏差校正和定點 DCT。

## 先開哪個檔案？

以下路徑都從 `C:\Users\User\Downloads\test\FPGA_80up` 開始。

- **看電路**　用 Vivado 2020.2 開啟 [`prj/cam.xpr`](prj/cam.xpr)，點「Open Block Design」查看 [`digcam.bd`](prj/cam.srcs/sources_1/bd/digcam/digcam.bd)。建置與接線步驟見 [`README_先看這裡.md`](README_先看這裡.md)。
- **展示或重測**　電腦上的檔案是 [`board/DIGCAM.ipynb`](board/DIGCAM.ipynb)，板上 Jupyter 開啟 `FPGA_80up/DIGCAM.ipynb`。「全部執行」顯示已存結果。板子空閒時可按「開始實板測試」，再跑最後一格列印。
- **直接列印**　用瀏覽器開啟 [`實板實驗比較_列印.html`](實板實驗比較_列印.html)。倍率計算見 [`DIGCAM_加速倍率說明.md`](DIGCAM_加速倍率說明.md)。

## 原始碼放在哪裡？

| 路徑 | 程式功用 |
|---|---|
| [`hw/ccdpp_dct.v`](hw/ccdpp_dct.v) | 主電路。透過 AXI4-Lite 接收影像，同一份電路可切換單路與八路運算。 |
| [`hw/build.tcl`](hw/build.tcl) | 建立 Vivado 專案、連接 IP、綜合、佈局繞線並產生電路檔。 |
| [`board/engine.c`](board/engine.c)、[`board/codec.c`](board/codec.c) | 實測時，[`engine.c`](board/engine.c) 負責切換版本、傳輸、計時及量化。ARM 版呼叫老師提供的 [`codec.c`](board/codec.c) 做 DCT。 |
| [`board/bench.py`](board/bench.py)、[`board/demo.py`](board/demo.py) | 前者編譯 C、載入電路、比對答案並存檔。後者供 Notebook 顯示結果、重測及列印。 |
| [`board/`](board/) 內的原 80 分版 C 程式與 `.h` 標頭檔 | [`main.c`](board/main.c) 啟動程式，[`ccd.c`](board/ccd.c) 讀圖，[`ccdpp.c`](board/ccdpp.c) 校正像素，[`cntrl.c`](board/cntrl.c) 控制流程與量化，[`codec.c`](board/codec.c) 做 DCT，[`uat.c`](board/uat.c) 輸出。 |
| [`board/profile.c`](board/profile.c) | 分別量測 CPU 做像素校正與 DCT 的耗時，協助找出最耗時的步驟。 |
| [`sim/reference.c`](sim/reference.c)、[`sim/tb_dct.sv`](sim/tb_dct.sv)、[`sim/verify_project.tcl`](sim/verify_project.tcl) | 產生參考資料、模擬兩種運算模式、重新開啟專案並驗證。模擬輸入與答案為 [`sim/image.mem`](sim/image.mem)、[`sim/reference.mem`](sim/reference.mem)。 |
| [`extra_CCDPP_only/`](extra_CCDPP_only/) | 只做像素校正的早期版本，含 [`hw/ccdpp.v`](extra_CCDPP_only/hw/ccdpp.v)、[`hw/build.tcl`](extra_CCDPP_only/hw/build.tcl)、[`sim/tb.sv`](extra_CCDPP_only/sim/tb.sv)。下表採用主電路的測試結果。 |

上板使用 [`board/digcam.bit`](board/digcam.bit) 與 [`board/digcam.hwh`](board/digcam.hwh) 這一對檔案。請保留整個 [`board/`](board/) 資料夾，讓 Notebook 找得到程式與數據。

## 實板測試結果

PYNQ 2.6.0，FPGA 時脈 100 MHz。同一張影像，每版暖機 1 次，再交錯執行 21 次取中位數。倍率以相同 GCC 設定下的 ARM 版為基準。

| GCC | 版本 | 運算時間 | 運算加速 | 含讀寫總時間 | 整體加速 |
|---|---|---:|---:|---:|---:|
| `-O2` | ARM 純軟體 | 10.070 ms | 1.00 倍 | 32.439 ms | 1.00 倍 |
| `-O2` | FPGA 單路 | 2.406 ms | 4.19 倍 | 24.747 ms | 1.31 倍 |
| `-O2` | **FPGA 八路** | **1.259 ms** | **8.00 倍** | **23.622 ms** | **1.37 倍** |
| `-O0` | ARM 純軟體 | 65.272 ms | 1.00 倍 | 88.416 ms | 1.00 倍 |
| `-O0` | FPGA 單路 | 2.838 ms | 23.00 倍 | 26.000 ms | 3.40 倍 |
| `-O0` | FPGA 八路 | 1.691 ms | 38.59 倍 | 24.834 ms | 3.56 倍 |

運算時間含 FPGA 資料傳輸與等待。總時間從開啟輸入檔到關閉輸出檔，另含量化與檔案讀寫，不含編譯、載入電路或比對。開啟 `-O2` 後 ARM 也大幅變快，所以相對倍率變小。

**正確性**　兩組設定的三個版本皆通過。量化前 8,192 個 DCT 係數一致，最終 16,384 筆輸出與老師的答案相符，錯誤 0 筆。

## 原始數據與驗證紀錄

| 要查的資料 | 檔案位置 |
|---|---|
| 最佳化後的主要結果 | [`board/run_O2_1695159318832934/times.csv`](board/run_O2_1695159318832934/times.csv) |
| 關閉最佳化的對照結果 | [`board/run_O0_1695159324500826/times.csv`](board/run_O0_1695159324500826/times.csv) |
| 每組測試的摘要與輸出 | 各 CSV 旁的 `summary.json`、`dct_*.txt`、`uat_ARM.txt`、`uat_PL1.txt`、`uat_out.txt`（八路）。CSV 時間單位為微秒，除以 1,000 即為毫秒。 |
| 輸入、標準答案與板端紀錄 | [`board/image.txt`](board/image.txt)、[`board/golden.txt`](board/golden.txt)、[`board/board_test.log`](board/board_test.log)。展示用摘要為 [`board/measured.json`](board/measured.json)。 |
| Vivado 模擬 | [`reports/project_console.txt`](reports/project_console.txt)。單路 133,120 週期，八路 18,432 週期，與實板計數一致。**7.22 倍**只比較兩種 FPGA 模式的核心週期。 |
| 硬體資源與時序 | [`utilization.rpt`](utilization.rpt)、[`hierarchy.rpt`](hierarchy.rpt)、[`timing.rpt`](timing.rpt)、[`drc.rpt`](drc.rpt)。使用 1,719 個 LUT、1,708 個暫存器、8 個 DSP、1 個 BRAM。100 MHz 時序通過，設計規則檢查有 8 項 DSP 管線警告、0 個錯誤。 |
