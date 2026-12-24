`timescale 1ns/1ps
`include "e203_defines.v"
module tb;
reg [31:0] a,b,ins;
wire [31:0] y;
wire [`E203_DECINFO_WIDTH-1:0] info;
wire r1,r2,wr,bad;
wire dot=info[`E203_DECINFO_ALU_DOT];
e203_exu_decode dec(.i_instr(ins),.i_pc(0),.i_prdt_taken(1'b0),.i_misalgn(1'b0),
.i_buserr(1'b0),.i_muldiv_b2b(1'b0),.dbg_mode(1'b0),.dec_info(info),
.dec_rs1en(r1),.dec_rs2en(r2),.dec_rdwen(wr),.dec_ilegl(bad));
e203_exu_alu_dpath alu(.alu_req_alu(1'b1),.alu_req_alu_dot(dot),
.alu_req_alu_op1(a),.alu_req_alu_op2(b),.alu_req_alu_res(y),
.alu_req_alu_add(1'b0),.alu_req_alu_sub(1'b0),.alu_req_alu_xor(1'b0),
.alu_req_alu_or(1'b0),.alu_req_alu_and(1'b0),.alu_req_alu_slt(1'b0),
.alu_req_alu_sltu(1'b0),.alu_req_alu_sll(1'b0),.alu_req_alu_srl(1'b0),
.alu_req_alu_sra(1'b0),.alu_req_alu_lui(1'b0),
`ifdef E203_SUPPORT_SHARE_MULDIV
.muldiv_req_alu(1'b0),
`endif
.bjp_req_alu(1'b0),.agu_req_alu(1'b0));
integer i,p,q;
initial begin
 ins=32'h54f6078b;
 for(i=0;i<4097;i=i+1)begin
  a=$random; b=$random;
  if(i==0)begin a=32'h80008000; b=a; end
  p=$signed(a[15:0])*$signed(b[15:0]);
  q=$signed(a[31:16])*$signed(b[31:16]);
  #1;
  if({dot,r1,r2,wr,bad,info[`E203_DECINFO_ALU_OP2IMM]}!==6'b111100 || y!==(p+q))
   begin $display("illegal flags %b",{dec.rv_all0s1s_ilgl,dec.rv_index_ilgl,dec.rv16_addi16sp_ilgl,dec.rv16_addi4spn_ilgl,dec.rv16_li_lui_ilgl,dec.rv16_sxxi_shamt_ilgl,dec.rv32_sxxi_shamt_ilgl,dec.rv32_dret_ilgl,dec.rv16_lwsp_ilgl,dec.legl_ops}); $display("FAIL %h %h got %h expected %h controls %b",a,b,y,p+q,{dot,r1,r2,wr,bad,info[`E203_DECINFO_ALU_OP2IMM]}); $finish; end
 end
 ins=32'h00f607b3; #1;
 if(dot!==0) $display("FAIL add decoded as dct2");
 else $display("PASS E203 decode 54f6078b, rs1/rs2/rd, signed ALU 4097/4097, ADD control");
 $finish;
end
endmodule

