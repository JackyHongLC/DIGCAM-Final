# DIGCAM 實板操作與 Vivado 建置

本專案採用老師的 Implementation 4 分工。PS 的 ARM 負責 SD 卡、控制、量化、輸出與驗證。PL 以 Verilog 實作 CCDPP 與定點 DCT。用 Vivado 2020.2 建置電路，板上 Linux 使用 GCC 編譯 C，Jupyter 負責介面。以下路徑相對於 FPGA_80up 資料夾。

## 先開哪個檔案

| 位置 | 用途 |
| --- | --- |
| prj/cam.xpr | Vivado 專案，請保留上一層的 hw 與 sim 資料夾。 |
| hw/ccdpp_dct.v、hw/build.tcl | 硬體完整原始碼、從空白資料夾重新建置的腳本。 |
| sim/tb_dct.sv、image.mem、reference.mem、reference.c | 模擬測試台、原始輸入、量化前的 C 參考值、產生參考值的程式。 |
| digcam.bit、digcam.hwh | 電路及對應的硬體描述。board 內有相同副本，上板要一併使用。 |
| board/DIGCAM.ipynb、demo.py | Jupyter 操作介面及報表。 |
| board/bench.py、engine.c、codec.c | 板端控制、計時、ARM 對照組、傳輸和量化。 |
| board/main.c、ccd.c、ccdpp.c、cntrl.c、codec.c、uat.c | 原 80 分版的檔案讀寫對照程式。使用原附的 .h。 |
| board/run_O2_*/、board/run_O0_*/ | 每組的 times.csv 逐次數據、summary.json 中位數、dct_*.txt 及 uat_*.txt。uat_out.txt 是八路輸出。 |
| board/DIGCAM_report.html | 離線列印。用瀏覽器開啟後按列印，紙張選 A4。 |
| reports/project_console.txt、project_sim.log | 重新開啟專案執行 Vivado 模擬的紀錄。 |
| timing.rpt、utilization.rpt、hierarchy.rpt、drc.rpt | 完成繞線後的時序、資源、階層與設計檢查。 |

## 第一次展示

1. Windows 電腦連到原本的板卡網路。由 PYNQ 的 Jupyter 檔案頁進入 FPGA_80up，開啟 DIGCAM.ipynb。若位址沒改，可試 http://192.168.2.99:9090/notebooks/FPGA_80up/DIGCAM.ipynb 。也可在板上 /home/xilinx/jupyter_notebooks/FPGA_80up 找到。
2. 選 Python 3，按「全部執行」（Run All）。先看到已保存的結果。現場測試要確定沒人正在使用 PL，起始為預設 base 電路，勾選確認後按「開始實板測試」。選 -O2 作主要比較。若無按鈕，改用第 2 節手動設定。請勿同時操作兩個 Notebook。
3. 實測會暫時切換 PL。結束後程式嘗試恢復 base，並在新 run_ 資料夾保存結果。回到最後一格按 Shift + Enter，列印速度表和加速倍率，下載 DIGCAM_latest.html。若中斷，請確認板子空閒後重新載入 base。
4. 建議截圖保存完整方塊圖、模擬 PASS、實板重測表格與最後一格印出的倍率。原始 CSV 請保留。板端時鐘顯示 2023 年，因此資料夾名稱中的時間只用於區分實驗，耗時使用單調時鐘。

## 在 Vivado 直接看專案

1. 選「開啟專案」（Open Project），選 prj/cam.xpr。點左側「開啟方塊圖」（Open Block Design）打開 digcam.bd，放大到適合視窗。
2. 在「模擬來源」（Simulation Sources）確認 sim_1 的頂層是 tb_dct。設計頂層為 digcam_wrapper，兩者不要交換。按「執行模擬 → 行為模擬」（Run Simulation → Run Behavioral Simulation），必要時按「執行到底」（Run All）。本次跑至 1,946,640 ns。模擬針對自製 IP 的 AXI4-Lite 介面，沒有模擬整個 Linux 系統。
3. 在 Tcl Console 尋找兩行 PASS 和 RTL PASS。波形可加上 uut 下的 busy、parallel_mode、cycles、vertical 和 block_id。超大型記憶體超出波形顯示上限時不影響比對。若要清楚看到短週期，請放大到一個 8 列區段。
4. 按「開啟實作設計」（Open Implemented Design），看 Report Timing Summary 與 Report Utilization。最後選 Generate Bitstream。已有可用的 bit 與 hwh。自行重建後請將新的一對檔案同步到 board，名稱都用 digcam。

## 若老師要看如何手動加入 IP

先在另一個空資料夾建立 RTL Project，板卡選 PYNQ-Z2，型號 xc7z020clg400-1。不要修改已驗證的原專案。

1. 按 Add Sources → Add or create design sources 加入 hw/ccdpp_dct.v。選 Create Block Design，命名 digcam。
2. 用「加入 IP」（Add IP，圖上的 ＋）加入 ZYNQ7 Processing System。按 Run Block Automation，套用板卡預設，將 DDR、FIXED_IO 外接。雙擊 PS 確認啟用 M_AXI_GP0 與 FCLK_CLK0 100 MHz。
3. 在空白處按右鍵「加入模組」（Add Module）→ ccdpp_dct。這是自己的 Verilog 硬體，用模組引用加入，不必先打包成 IP。接著再用 Add IP 加入 AXI Protocol Converter、Processor System Reset、Constant。單一 IP 對應一個 AXI4-Lite 從屬介面。
4. 依下表接線，轉換器的輸入端為 AXI3、輸出端為 AXI4-Lite，位寬 32 位元。Constant 設 1 位元、數值 1。

| 來源 | 要連到的位置 |
| --- | --- |
| PS 的 M_AXI_GP0 | 轉換器 S_AXI |
| 轉換器 M_AXI | ccdpp_dct_0 的 s_axi |
| PS 的 FCLK_CLK0 | PS 的 M_AXI_GP0_ACLK、轉換器 aclk、運算模組 aclk、重置模組 slowest_sync_clk |
| PS 的 FCLK_RESET0_N | 重置模組 ext_reset_in，低有效 |
| Constant 的 dout | 重置模組 dcm_locked |
| 重置模組 peripheral_aresetn | 轉換器 aresetn、運算模組 aresetn |

5. 在 Address Editor 設基底 0x40000000，範圍 4K。按 Validate Design 並儲存。右鍵 digcam.bd → Generate Output Products → Create HDL Wrapper，將 digcam_wrapper 設為頂層。用 Add Simulation Sources 加入 sim/tb_dct.sv、sim/image.mem、sim/reference.mem，模擬頂層設 tb_dct。
6. 依序跑模擬、Run Synthesis、Run Implementation、Generate Bitstream。輸出在 prj/cam.runs/impl_1/digcam_wrapper.bit 及 prj/cam.gen/sources_1/bd/digcam/hw_handoff/digcam.hwh。板上以 PYNQ Overlay 載入，無須另外開 Vitis IDE。

若要自動重建，從 FPGA_80up 開 Windows PowerShell，在新的空目錄執行以下指令。腳本會建立 prj，請勿與舊專案共用建置目錄。

```powershell
New-Item -ItemType Directory -Path .\new_build
Set-Location .\new_build
& 'C:\Xilinx\Vivado\2020.2\bin\vivado.bat' -mode batch -source ../hw/build.tcl
```

## 原理與數據解讀

每列含 128 個像素及 2 個校正值。兩個校正值用帶符號 9 位元加總再除以 2，向零截斷。每個像素減掉偏差後保留低 8 位元。8 列為一批，每批有 16 個 8×8 區塊，一張圖共 128 個區塊。先做橫向再做縱向 DCT。係數依原始 codec.c 使用 Q15，把第零頻率的正規化併入係數。保留原始 GCC 短整數表的符號行為，最後向零截斷。PS 讀回量化前的係數，依原本表格做移位量化，每個係數輸出兩個有號位元組。

硬體暫存器偏移量為 0x00 識別碼 0x44435433、0x04 控制與忙碌狀態、0x08 已完成批數、0x0C 最近一批計數。0x40 起放每列校正值，0x400 起放像素，0x800 起讀回 DCT。控制寫入 1 為單路、3 為八路。單路每拍只啟用一個有效乘積，八路同時計算八個乘積。兩種模式共享同一份硬體，故不能用此實驗宣稱單路設計的面積。

XSim 逐筆核對每種模式 8,192 個 DCT 係數，均為 0 錯誤。單路與八路核心使用 133,120 和 18,432 週期，7.22 倍。加上此測試台產生的 AXI 交易後為 154,674 和 39,978 週期，3.87 倍。這一項依測試台時序而變。實板單路與八路核心計數與 XSim 一致。

實板 PYNQ 2.6.0，PL 100 MHz，兩種最佳化等級各跑三版，每版暖機一次再交錯測 21 次。主要比較用相同 -O2。ARM 純軟體運算 10.070 ms，單路 2.406 ms，八路 1.259 ms，八路相對 ARM 加速 8.00 倍。含輸出入分別為 32.439、24.747、23.622 ms，加速 1.37 倍。原課程 -O0 對照運算 38.59 倍，含輸出入 3.56 倍。倍率用未四捨五入的時間中位數計算。

運算包括 CCDPP 和 DCT，硬體版含 AXI 傳輸和輪詢。完整時間從開啟輸入檔到關閉輸出檔，含量化及記憶體驗證副本，未含程式啟動、載入電路及答案比對。未清除檔案快取、未強制同步落盤，故不能當作純 SD 卡速度。ARM 基準由 engine.c 呼叫原 codec.c，三版共用相同檔案及量化流程。只測老師給的影像。

完成繞線後使用 1,719 個 LUT、1,708 個暫存器、8 個 DSP 和 1 個 Block RAM Tile。WNS 為 +2.211 ns，WHS 為 +0.044 ns，通過 100 MHz。DRC 有 8 項 DPOP-2 乘法器管線建議、0 個錯誤。板卡預設有 GP0 頻率欄位傳播警告，已核對 HWH 的時鐘接腳與板端 FCLK0 均為 100 MHz。
