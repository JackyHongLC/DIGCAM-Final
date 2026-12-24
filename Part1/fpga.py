from pathlib import Path
from shutil import copytree,ignore_patterns
src=Path('../../lab4/TCORE_E203_dot_version')
dst=Path('TCore20')
if not dst.exists():
    copytree(src,dst,ignore=ignore_patterns('db','incremental_db','output_files','*.bak','*.qws'))
core=dst/'rtl/core'
def change(name,a,b):
    p=core/name
    s=p.read_bytes()
    if b.encode() in s: return
    assert s.count(a.encode())==1
    p.write_bytes(s.replace(a.encode(),b.encode()))
change('e203_exu_decode.v','rv32_resved0 & rv32_func3_000 & rv32_func7_0000001;',"(opcode == 7'b0001011) & rv32_func3_000 & (rv32_func7 == 7'b0101010); // dct2")
change('e203_exu_alu_dpath.v','wire [`E203_XLEN-1:0] dot_res = add_1_2 + add_3_4;',"""// dct2 replaces the Lab4 DOT slot
  wire signed [31:0] dct_lo = $signed(alu_req_alu_op1[15:0]) * $signed(alu_req_alu_op2[15:0]);
  wire signed [31:0] dct_hi = $signed(alu_req_alu_op1[31:16]) * $signed(alu_req_alu_op2[31:16]);
  wire [31:0] dot_res = dct_lo + dct_hi;""")

change('e203_exu_decode.v','| (rv32_amo & (~rv32_lr_w))','| rv32_dot | (rv32_amo & (~rv32_lr_w))')
change('e203_exu_decode.v',"  assign rv_index_ilgl = 1'b0;","  `endif\n  `ifdef E203_RFREG_NUM_IS_32\n  assign rv_index_ilgl = 1'b0;")

core=dst/'pll/pll_32m5'
change('pll_32m5.v','clk0_multiply_by = 13,','clk0_multiply_by = 8,')
change('pll_32m5.v','CLK0_MULTIPLY_BY NUMERIC "13"','CLK0_MULTIPLY_BY NUMERIC "8"')
p=core/'pll_32m5.v'
p.write_bytes(p.read_bytes().replace(b'"32.500000',b'"20.000000'))
