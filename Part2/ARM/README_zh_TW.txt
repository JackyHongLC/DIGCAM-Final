PYNQ-Z2 DIGCAM 60/70/80 接手包（根據上傳的 DIGCAM/SYSLEVEL 改編）
=====================================================
1. 板上 Linux 終端執行：uname -m; gcc --version; lsblk -f; findmnt -T /home/xilinx
2. 把整個資料夾複製到板上的 /home/xilinx/DIGCAM_PYNQ（PYNQ Linux SD 開機映像的 rootfs 通常位於 microSD；請用 findmnt/lsblk 驗證）
3. cd /home/xilinx/DIGCAM_PYNQ
4. bash test.sh
   三個 PASS、每檔 16384 行才算初步正確，並檢查 file digcam60 為 ARM 執行檔。
5. 課堂演示：
   60：./digcam60                  # image_data.h 內建陣列，printf 16384 數字
   70：./digcam70                  # 讀目錄內 image.txt，printf 16384 數字
   80：./digcam80 unused result80.txt image.txt   # 用 fopen 從卡上讀 image.txt 並寫 result80.txt
   cmp result80.txt golden.txt    # 不應有輸出（完全一致）

關鍵：原始 main.c 以 argv[2] 當輸出檔、argv[3] 當輸入檔，argv[1] 未使用！
不要直接 ./digcam80，會覆寫預設 uat_out.txt；已將老師標準答案改存 golden.txt。
60/70 的 UatSend 經 printf 輸出；80 恢復原始的 fprintf(outputFileHandle,...)。
60 的 ccd.c 使用 image_data.h C 陣列；70/80 使用原始 fscanf() 讀取 image.txt。
實際有無經 SD 卡請在板上透過 lsblk -f 和 findmnt -T 工作路徑確認。

Part 1 FPGA 90 分完全是另一件事；這份包沒有 RISC-V PL 核心、bitstream。
