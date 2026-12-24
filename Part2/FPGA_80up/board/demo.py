"""DIGCAM 實板量測、中文顯示與 A4 列印。可在一般電腦離線查看已存的實驗。"""
from pathlib import Path
import json, csv, statistics, html, io, contextlib, platform
ROOT=Path(__file__).resolve().parent
LABELS={"ARM":"ARM 純軟體","PL1":"FPGA 單路","PL8":"FPGA 八路"}
MODES=("ARM","PL1","PL8")

def saved(opt="2"):
    data=json.loads((ROOT/"measured.json").read_text(encoding="utf-8"))[str(opt)]
    base=ROOT/data["folder"]
    if (base/"summary.json").exists():
        data=json.loads((base/"summary.json").read_text())
        check(data)
    return data

def check(data):
    base=ROOT/data["folder"]
    ref=(ROOT/"golden.txt").read_text().split()
    if len(ref)!=16384: raise ValueError("標準答案筆數有誤")
    raw=(base/"dct_ARM.txt").read_text().split()
    if len(raw)!=8192: raise ValueError("DCT 筆數有誤")
    with (base/"times.csv").open() as f: rows=list(csv.DictReader(f))
    for tag in MODES:
        if (base/("dct_"+tag+".txt")).read_text().split()!=raw: raise ValueError("DCT 比對失敗")
        path="uat_out.txt" if tag=="PL8" else "uat_"+tag+".txt"
        if (base/path).read_text().split()!=ref: raise ValueError("輸出比對失敗")
        part=[r for r in rows if r["mode"]==tag]
        if len(part)!=data["repeats"]:raise ValueError("試次有誤")
        for i,k in enumerate(("compute_us","with_files_us","pl_cycles")):
            x=statistics.median(float(r[k]) for r in part)
            if abs(x-data["median"][tag][i])>0.001:raise ValueError("中位數不符")
    return True

def measure(opt="2",repeat=21):
    if platform.machine()!="armv7l":raise RuntimeError("實測需在 PYNQ-Z2 的 Jupyter 上執行。")
    import pynq,bench
    original=pynq.PL.bitfile_name
    if not original or not str(original).endswith("/base/base.bit"):
        raise RuntimeError("目前板子未載入預設 base 電路。請先確認其他實驗已結束，並載入 base。")
    log=io.StringIO()
    try:
        with contextlib.redirect_stdout(log):
            data=bench.run(repeat,str(opt),True)
    finally:
        if pynq.PL.bitfile_name!=original:
            pynq.Overlay(original)
    if pynq.PL.bitfile_name!=original:raise RuntimeError("請檢查預設電路是否恢復")
    check(data)
    (ROOT/data["folder"]/"test.log").write_text(log.getvalue(),encoding="utf-8")
    return data

def table(data):
    m=data["median"]
    return [(LABELS[k],m[k][0]/1000,m["ARM"][0]/m[k][0],m[k][1]/1000,
             m["ARM"][1]/m[k][1],int(m[k][2])) for k in MODES]

def print_results(data):
    t=table(data)
    print("DIGCAM 實板測試  |  PYNQ-Z2  |  GCC -O%s  |  %d 次取中位數"%(data["opt"],data["repeats"]))
    print("版本         運算時間    運算加速    含讀寫時間    整體加速    PL 週期")
    for n,a,b,c,d,e in t:
        print("%s   %8.3f ms   %6.2f 倍    %8.3f ms   %5.2f 倍   %s"%(n,a,b,c,d,format(e,",") if e else "—"))
    print("ARM → 八路 FPGA　運算加速 %.2f 倍，運算時間減少 %.2f%%"%(t[2][2],100-100/t[2][2]))
    print("ARM → 八路 FPGA　含檔案讀寫加速 %.2f 倍，總時間減少 %.2f%%"%(t[2][4],100-100/t[2][4]))
    print("單路 → 八路 FPGA　PL 核心週期加速 %.2f 倍，含傳輸運算加速 %.2f 倍"%(t[1][5]/t[2][5],t[1][1]/t[2][1]))
    print("量化前 8,192 個 DCT 係數一致。各版本 16,384 筆最終輸出，錯誤 %d 筆。"%data["mismatches"])
    print("原始紀錄在 "+data["folder"]+"/times.csv")

STYLE="""<style>
.cam{font:15px/1.55 'Microsoft JhengHei','Noto Sans CJK TC',sans-serif;color:#123248;background:#fff;max-width:900px;margin:auto;padding:22px;border-top:6px solid #147866;text-align:left}
.cam *{box-sizing:border-box}.cam .line{display:flex;justify-content:space-between;align-items:center;gap:14px}.cam h1,.cam h2{margin:12px 0;color:#123248;font-weight:700;line-height:1.35}.cam h1{font-size:27px}.cam h2{font-size:18px}
.cam .meta{font-size:13px;letter-spacing:1px;color:#23695d;font-weight:bold}.cam .note{font-size:13px;color:#426173;margin:8px 0}.cam .metrics{display:flex;gap:10px;margin:16px 0}
.cam .metrics div{padding:11px 15px;background:#ecf6f3;flex:1;border-left:3px solid #147866}.cam strong{display:block;font-size:28px;line-height:1.4;color:#096950;font-variant-numeric:tabular-nums}
.cam table{border-collapse:collapse;width:100%;font-size:14px;font-variant-numeric:tabular-nums;margin:6px 0 14px}.cam td,.cam th{padding:8px 5px;border-bottom:1px solid #ccd9dc;text-align:right;white-space:nowrap}.cam th{color:#365569;background:#f2f5f6}.cam td:first-child,.cam th:first-child{text-align:left}.cam tbody tr:last-child{font-weight:bold;color:#116653}.cam .bar{display:grid;grid-template-columns:105px 1fr 95px;align-items:center;gap:10px;margin:7px 0;font-size:14px}.cam .bar b{text-align:right}.cam .rail{background:#edf1f4}.cam .rule{margin-top:14px;border-top:1px solid #ccd9dc;padding-top:10px}.cam button{border:0;background:#116653;color:white;padding:9px 16px;border-radius:5px;cursor:pointer}
@page{size:A4 portrait;margin:14mm}@media print{body{margin:0}.cam{padding:10px 0;break-inside:avoid;print-color-adjust:exact;-webkit-print-color-adjust:exact}.cam button{display:none}.cam h1{font-size:23px}.cam td,.cam th{font-size:12px}.cam .note{font-size:12px}.cam .metrics div{padding:8px}}
</style>"""

def report(data,other=None,printing=False):
    t=table(data)
    a=t[2][2]; b=t[2][4]
    button='<button onclick="window.print()">列印或另存 PDF</button>' if printing else ""
    parts=[STYLE,'<section class="cam"><div class="line"><div class="meta">DIGCAM　/　PYNQ-Z2　/　實板量測</div>'+button+'</div>',
           '<h1>影像前處理與定點 DCT 的硬體加速</h1>',
           '<div class="note">Implementation 4　｜　ARM Cortex-A9　｜　PL %.0f MHz　｜　GCC -O%s　｜　每版 %d 次，中位數</div>'%(data["clock_mhz"],data["opt"],data["repeats"]),
           '<div class="metrics"><div>含傳輸的運算加速<strong>%.2f 倍</strong></div><div>含檔案讀寫加速<strong>%.2f 倍</strong></div><div>最終輸出錯誤<strong>%d / 16,384</strong></div></div>'%(a,b,data["mismatches"]),
           '<h2>每張影像的處理時間</h2><table><thead><tr><th>版本</th><th>運算 ms</th><th>運算加速</th><th>含讀寫 ms</th><th>整體加速</th><th>PL 週期</th></tr></thead><tbody>']
    for n,x,y,z,w,e in t:
        parts.append('<tr><td>%s</td><td>%.3f</td><td>%.2f 倍</td><td>%.3f</td><td>%.2f 倍</td><td>%s</td></tr>'%(n,x,y,z,w,format(e,",") if e else "—"))
    parts.append('</tbody></table><h2>運算耗時比較</h2>')
    for r,col in zip(t,["#526b83","#3883a6","#12816c"]):
        parts.append('<div class="bar"><span>%s</span><div class="rail"><div style="width:%.3f%%;height:14px;background:%s"></div></div><b>%.3f ms</b></div>'%(r[0],100*r[1]/max(x[1] for x in t),col,r[1]))
    parts.append('<p>八路 FPGA 相較 ARM，運算時間減少 %.1f%%，含檔案讀寫總時間減少 %.1f%%。讀取文字、量化與輸出仍由 ARM 執行，因此整體改善小於運算改善。</p>'%(100-100/a,100-100/b))
    if other:
        u=table(other)
        parts.append('<h2>編譯最佳化的影響</h2><div>同樣使用 -O%s，ARM 與八路 FPGA 的運算分別為 %.3f 和 %.3f ms，運算加速 %.2f 倍。含檔案讀寫分別為 %.3f 和 %.3f ms，整體加速 %.2f 倍。</div>'%(other["opt"],u[0][1],u[2][1],u[2][2],u[0][3],u[2][3],u[2][4]))
    parts.append('<h2>驗證與計時範圍</h2><div class="note">同一張 64 × 130 影像。每列 128 個像素加 2 個校正值。三版的 8,192 個 DCT 係數一致，各版最終輸出 16,384 筆皆符合標準答案。</div>')
    parts.append('<div class="note">加速倍率為同一編譯設定的 ARM 中位時間除以該版中位時間。運算含 CCDPP、DCT 與必要的 AXI 傳輸。總時間從開啟輸入到關閉輸出，含量化與 Linux 檔案快取，不含載入電路、編譯及答案比對。</div>')
    parts.append('<div class="note rule">XSim 模擬與實板核心計數皆為單路 133,120 週期、八路 18,432 週期，核心加速 7.22 倍。兩種模式使用同一個 IP。<br>資料來源　'+html.escape(data["folder"])+'/times.csv　｜　板端檔案系統　'+html.escape(data["output_mount"])+'</div></section>')
    return "".join(parts)

def export(data,other=None,filename="DIGCAM_report.html"):
    out=ROOT/filename
    out.write_text('<!doctype html><html lang="zh-Hant"><meta charset="utf-8"><title>DIGCAM 實板加速實驗</title><body>'+report(data,other,True)+'</body></html>',encoding="utf-8")
    return out
