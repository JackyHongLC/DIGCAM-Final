`timescale 1ns/1ps
// DIGCAM Implementation 2. One outstanding read and write, separate AW/W capture.
// 0x00 ID, 0x04 write two signed reference samples to start, 0x08 row counter,
// 0x0c {23'b0,bias,busy}, 0x100..17c write raw words / read corrected words.
module ccdpp (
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
    reg [31:0] raw [0:31];
    reg [31:0] corrected [0:31];
    reg [4:0] idx;
    reg [31:0] rows;
    reg busy;
    reg signed [7:0] bias;

    // Widen before adding! Signed division by 2 truncates toward zero, like C.
    wire signed [8:0] a = {data[7],data[7:0]};
    wire signed [8:0] b = {data[15],data[15:8]};
    wire signed [8:0] sum = a + b;
    wire signed [8:0] mean = sum / 9'sd2;
    wire [31:0] pixels = raw[idx];
    wire [31:0] result;
    genvar lane;
    generate for (lane=0; lane<4; lane=lane+1) begin : subtract
        // Keep the low byte of each difference, exactly as GCC signed char.
        assign result[8*lane+:8] = pixels[8*lane+:8] - bias;
    end endgenerate

    assign s_axi_awready = aresetn && !have_a && !s_axi_bvalid;
    assign s_axi_wready  = aresetn && !have_d && !s_axi_bvalid;
    assign s_axi_arready = aresetn && !s_axi_rvalid;
    integer j;
    always @(posedge aclk) begin
        if (!aresetn) begin
            have_a <= 0; have_d <= 0; s_axi_bvalid <= 0; s_axi_bresp <= 0;
            busy <= 0; idx <= 0; rows <= 0; bias <= 0;
        end else begin
            if (s_axi_bvalid && s_axi_bready) s_axi_bvalid <= 0;
            if (s_axi_awvalid && s_axi_awready) begin
                addr <= s_axi_awaddr; have_a <= 1;
            end
            if (s_axi_wvalid && s_axi_wready) begin
                data <= s_axi_wdata; strb <= s_axi_wstrb; have_d <= 1;
            end
            if (have_a && have_d) begin
                have_a <= 0; have_d <= 0; s_axi_bvalid <= 1; s_axi_bresp <= 0;
                if (busy || addr[1:0] != 0) s_axi_bresp <= 2'b10;
                else if (addr[11:7] == 5'h02) begin
                    for (j=0;j<4;j=j+1)
                        if (strb[j]) raw[addr[6:2]][8*j+:8] <= data[8*j+:8];
                end else if (addr == 12'h004 && strb[1:0] == 2'b11) begin
                    bias <= mean[7:0]; idx <= 0; busy <= 1;
                end else s_axi_bresp <= 2'b10;
            end
            if (busy) begin
                corrected[idx] <= result;
                idx <= idx + 1'b1;
                if (idx == 31) begin
                    busy <= 0; rows <= rows + 1'b1;
                end
            end
        end
    end
    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_rvalid <= 0; s_axi_rdata <= 0; s_axi_rresp <= 0;
        end else if (s_axi_arready && s_axi_arvalid) begin
            s_axi_rvalid <= 1; s_axi_rresp <= 0;
            case (s_axi_araddr)
                12'h000: s_axi_rdata <= 32'h43434432;
                12'h008: s_axi_rdata <= rows;
                12'h00c: s_axi_rdata <= {23'b0,bias,busy};
                default: begin
                    if (!busy && s_axi_araddr[11:7]==5'h02 && s_axi_araddr[1:0]==0)
                        s_axi_rdata <= corrected[s_axi_araddr[6:2]];
                    else begin s_axi_rdata <= 0; s_axi_rresp <= 2'b10; end
                end
            endcase
        end else if (s_axi_rvalid && s_axi_rready) s_axi_rvalid <= 0;
    end
endmodule
