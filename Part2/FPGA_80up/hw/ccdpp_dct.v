`timescale 1ns/1ps
// DIGCAM Implementation 3. 8-row CCDPP + fixed-point DCT, 1 or 8 active lanes.
module ccdpp_dct (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK",
       X_INTERFACE_PARAMETER = "XIL_INTERFACENAME aclk, ASSOCIATED_BUSIF s_axi, ASSOCIATED_RESET aresetn" *)
    input wire aclk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST",
       X_INTERFACE_PARAMETER = "XIL_INTERFACENAME aresetn, POLARITY ACTIVE_LOW" *)
    input wire aresetn,
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME s_axi, PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 12, READ_WRITE_MODE READ_WRITE" *)
    input wire [11:0] s_axi_awaddr,
    input wire [2:0] s_axi_awprot,
    input wire s_axi_awvalid,
    output wire s_axi_awready,
    input wire [31:0] s_axi_wdata,
    input wire [3:0] s_axi_wstrb,
    input wire s_axi_wvalid,
    output wire s_axi_wready,
    output reg [1:0] s_axi_bresp,
    output reg s_axi_bvalid,
    input wire s_axi_bready,
    input wire [11:0] s_axi_araddr,
    input wire [2:0] s_axi_arprot,
    input wire s_axi_arvalid,
    output wire s_axi_arready,
    output reg [31:0] s_axi_rdata,
    output reg [1:0] s_axi_rresp,
    output reg s_axi_rvalid,
    input wire s_axi_rready
);
    reg have_a, have_d;
    reg [11:0] addr;
    reg [31:0] data;
    reg [3:0] strb;
    // Input is eight complete rows, split into 64-bit pixel groups and two
    // black-reference samples per row. DCT coefficients are returned before
    // quantization in raster order, two signed 16-bit values per AXI read.
    reg [31:0] lo[0:127], hi[0:127];
    reg [7:0] bias[0:7];
    reg [15:0] even_dct[0:511], odd_dct[0:511];
    reg busy, parallel_mode, vertical, issue;
    reg [31:0] cycles, tiles;
    reg [3:0] block_id;
    reg [5:0] dot;
    reg [2:0] serial_lane;
    wire [2:0] major=dot[5:3], freq=dot[2:0];
    wire [6:0] group_addr={major,block_id};
    wire signed [8:0] ref0={data[7],data[7:0]};
    wire signed [8:0] ref1={data[15],data[15:8]};
    wire signed [8:0] avg=(ref0+ref1)/9'sd2;
    // Q15 cosine matrix from SYSLEVEL codec.c. As in GCC, 32768 in a
    // signed short becomes -32768. Fold C(0) into it to obtain -23170.
    function [127:0] cos_vec;
        input [2:0] f;
        begin
            case(f)
                0: cos_vec = 128'ha57ea57ea57ea57ea57ea57ea57ea57e;
                1: cos_vec = 128'h82769593b8e4e70818f8471c6a6d7d8a;
                2: cos_vec = 128'h764130fbcf0589bf89bfcf0530fb7641;
                3: cos_vec = 128'h959318f87d8a471cb8e48276e7086a6d;
                4: cos_vec = 128'h5a82a57ea57e5a825a82a57ea57e5a82;
                5: cos_vec = 128'hb8e47d8ae70895936a6d18f88276471c;
                6: cos_vec = 128'h30fb89bf7641cf05cf05764189bf30fb;
                7: cos_vec = 128'he708471c95937d8a82766a6db8e418f8;
            endcase
        end
    endfunction

    // During a row pass, v runs fastest. During a column pass, u runs
    // fastest. The 8 independent banks allow a complete column in one read.
    reg [63:0] raw_q;
    reg [7:0] bias_q;
    reg [127:0] cos_q;
    reg [2:0] lane_q;
    reg [6:0] valid, first_term, last_term;
    reg [5:0] tag[0:6];
    wire signed [44:0] products[0:7];
    reg signed [44:0] pairs[0:3], halves[0:1], dot_sum, accum, completed;
    reg writeback;
    reg [5:0] dest_d;
    wire commit=writeback;
    wire [5:0] dest=dest_d;
    wire [8:0] out_addr={dest[2:0],block_id,dest[5:4]};
    // Equivalent to C truncation toward zero after dividing by 2^32.
    wire signed [15:0] floor_value={{3{completed[44]}},completed[44:32]};
    wire [15:0] coeff=floor_value + (completed[44] && |completed[31:0]);
    genvar k;
    generate for(k=0;k<8;k=k+1) begin: lanes
        reg signed [25:0] tmp[0:7];
        reg signed [25:0] column_q, operand;
        reg signed [15:0] weight;
        reg signed [41:0] mul, mul_q;
        wire signed [7:0] pix=raw_q[8*k+:8]-bias_q;
        always @(posedge aclk) begin
            if(commit && !vertical && dest[5:3]==k) tmp[dest[2:0]] <= completed[25:0];
            column_q <= tmp[major];
            if(parallel_mode || lane_q==k)
                operand <= vertical ? column_q : {{18{pix[7]}},pix};
            else operand <= 0;
            weight <= cos_q[16*k+:16];
            mul <= operand * weight;
            mul_q <= mul;
        end
        assign products[k]={{3{mul_q[41]}},mul_q};
    end endgenerate
    // Pipeline: input, operand, multiply, product, pairs, halves, sum.
    // Completed results use a further register so commits see a stable value.
    integer n;
    always @(posedge aclk) begin
        raw_q <= {hi[group_addr],lo[group_addr]};
        bias_q <= bias[major];
        cos_q <= cos_vec(freq);
        lane_q <= serial_lane;
        tag[0] <= dot;
        for(n=1;n<7;n=n+1) tag[n] <= tag[n-1];
        for(n=0;n<4;n=n+1) pairs[n] <= products[2*n]+products[2*n+1];
        halves[0] <= pairs[0]+pairs[1];
        halves[1] <= pairs[2]+pairs[3];
        dot_sum <= halves[0]+halves[1];
        if(valid[6]) begin
            if(first_term[6]) begin accum<=dot_sum; completed<=dot_sum; end
            else begin accum<=accum+dot_sum; completed<=accum+dot_sum; end
        end
        dest_d <= tag[6];
        if(!aresetn) begin
            valid<=0; first_term<=0; last_term<=0; writeback<=0;
        end else begin
            valid <= {valid[5:0],issue};
            first_term <= {first_term[5:0],parallel_mode || serial_lane==0};
            last_term <= {last_term[5:0],parallel_mode || serial_lane==7};
            writeback <= valid[6] && last_term[6];
        end
    end
    assign s_axi_awready = aresetn && !have_a && !s_axi_bvalid;
    assign s_axi_wready  = aresetn && !have_d && !s_axi_bvalid;
    assign s_axi_arready = aresetn && !s_axi_rvalid;
    always @(posedge aclk) begin
        if (!aresetn) begin
            have_a<=0; have_d<=0; s_axi_bvalid<=0; s_axi_bresp<=0;
            busy<=0; issue<=0; cycles<=0; tiles<=0; parallel_mode<=0;
            vertical<=0; block_id<=0; dot<=0; serial_lane<=0;
        end else begin
            if(s_axi_bvalid && s_axi_bready) s_axi_bvalid<=0;
            if(s_axi_awvalid && s_axi_awready) begin addr<=s_axi_awaddr; have_a<=1; end
            if(s_axi_wvalid && s_axi_wready) begin
                data<=s_axi_wdata; strb<=s_axi_wstrb; have_d<=1;
            end
            if(have_a && have_d) begin
                have_a<=0; have_d<=0; s_axi_bvalid<=1; s_axi_bresp<=0;
                if(busy || addr[1:0]!=0 || strb!=15) s_axi_bresp<=2'b10;
                else if(addr[11:10]==2'b01) begin
                    if(addr[2]) hi[addr[9:3]]<=data;
                    else lo[addr[9:3]]<=data;
                end else if(addr[11:5]==7'h02) bias[addr[4:2]]<=avg[7:0];
                else if(addr==4 && data[0]) begin
                    busy<=1; issue<=1; parallel_mode<=data[1]; cycles<=0;
                    dot<=0; serial_lane<=0; block_id<=0; vertical<=0;
                end else s_axi_bresp<=2'b10;
            end
            if(busy) cycles<=cycles+1'b1;
            if(issue) begin
                if(parallel_mode || serial_lane==7) begin
                    serial_lane<=0; dot<=dot+1'b1;
                    if(dot==63) issue<=0;
                end else serial_lane<=serial_lane+1'b1;
            end
            if(commit) begin
                if(vertical) begin
                    if(dest[3]) odd_dct[out_addr]<=coeff;
                    else even_dct[out_addr]<=coeff;
                end
                if(dest==63) begin
                    if(vertical && block_id==15) begin
                        busy<=0; tiles<=tiles+1'b1;
                    end else begin
                        issue<=1; vertical<=!vertical;
                        if(vertical) block_id<=block_id+1'b1;
                    end
                end
            end
        end
    end
    always @(posedge aclk) begin
        if(!aresetn) begin
            s_axi_rvalid<=0; s_axi_rdata<=0; s_axi_rresp<=0;
        end else if(s_axi_arready && s_axi_arvalid) begin
            s_axi_rvalid<=1; s_axi_rresp<=0;
            case(s_axi_araddr)
                0: s_axi_rdata<=32'h44435433;
                4: s_axi_rdata<={30'b0,parallel_mode,busy};
                8: s_axi_rdata<=tiles;
                12: s_axi_rdata<=cycles;
                default: begin
                    if(!busy && s_axi_araddr[11] && s_axi_araddr[1:0]==0)
                        s_axi_rdata<={odd_dct[s_axi_araddr[10:2]],even_dct[s_axi_araddr[10:2]]};
                    else begin s_axi_rdata<=0; s_axi_rresp<=2'b10; end
                end
            endcase
        end else if(s_axi_rvalid && s_axi_rready) s_axi_rvalid<=0;
    end
endmodule
