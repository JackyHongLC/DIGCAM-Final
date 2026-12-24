# Part 1　RISC-V 自訂指令

gprof 顯示大部分時間都花在 DCT，所以我們先把重複的內積存起來，再用 dct2 一次做兩組 16 位元乘法並相加。

### Spike 和 QEMU

用 Lab 1～3 的 Ubuntu VM，先準備好 GCC、gprof、Python 3、工具鏈、PK、Spike 和 QEMU 原始碼。`~/riscv-lab-env.sh` 要有 S、Q（原始碼路徑）、E、L（工具鏈前綴）和 PK（proxy kernel 路徑）。

在乾淨的 VM 進入 Part1，執行 `bash verify80.sh`。腳本會建立 `~/digcam-build`，跑效能測試，再編譯兩套模擬器。兩套都要通過 4,160 組指令測試和 16,384 筆影像比對。

### T-Core

1. 用 Quartus 18.1 開啟 `TCore20/T_CORE.qpf`，執行完整編譯。專案主時脈設為 20 MHz，RTL 已包含 dct2。
2. 切到 MAX10 JTAG，用 Programmer 選擇 T-Core，確認元件為 10M50DAF484，載入 `output_files/T_CORE.sof`，勾選 Program/Configure 後按 Start。
3. 完成前面的 VM 測試後，在 Part1 執行 `bash board.sh`。這一步會用 Lab 4 的 sirv-e-sdk 編譯韌體。
4. 切到 RISC-V JTAG，將裝置接到 VM。進入 `~/digcam-build/sdk` 執行 `make upload PROGRAM=digcam`，這會寫入板上的 Flash。
5. 用 `sudo screen /dev/ttyUSB0 115200` 連線，埠號依實際裝置調整。重設板子後檢查是否印出 `DIGCAM bytes=16384 mismatches=0`。

[測試截圖及紀錄](evidence/) 包含 gprof、Spike、QEMU、RTL、Quartus 和終端輸出。燒錄截圖的校驗碼是 00E3ABA4，終端截圖未顯示埠號。
