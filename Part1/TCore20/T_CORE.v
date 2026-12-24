// ============================================================================
// Copyright (c) 2019 by Terasic Technologies Inc.
// ============================================================================
//
// Permission:
//
//   Terasic grants permission to use and modify this code for use
//   in synthesis for all Terasic Development Boards and Altera Development 
//   Kits made by Terasic.  Other use of this code, including the selling 
//   ,duplication, or modification of any portion is strictly prohibited.
//
// Disclaimer:
//
//   This VHDL/Verilog or C/C++ source code is intended as a design reference
//   which illustrates how these types of functions can be implemented.
//   It is the user's responsibility to verify their design for
//   consistency and functionality through the use of formal
//   verification methods.  Terasic provides no warranty regarding the use 
//   or functionality of this code.
//
// ============================================================================
//           
//  Terasic Technologies Inc
//  9F., No.176, Sec.2, Gongdao 5th Rd, East Dist, Hsinchu City, 30070. Taiwan
//  
//  
//                     web: http://www.terasic.com/  
//                     email: support@terasic.com
//
// ============================================================================
//Date:  Fri Apr 26 16:45:57 2019
// ============================================================================

`default_nettype none

module T_CORE(

      ///////// Clocks /////////
      input              ADC_CLK_10,
      input              MAX10_CLK1_50,
      input              MAX10_CLK2_50,

      ///////// KEY /////////
      input    [ 1: 0]   KEY,

      ///////// SW /////////
      input    [ 3: 0]   SW,

      ///////// LED /////////
      output   [ 3: 0]   LED,

      ///////// GPIO /////////
      inout    [23: 0]   GPIO,

      ///////// TMD /////////
      inout    [ 7: 0]   TMD_D,

      ///////// EX /////////
      output             EX_LED_RGB_D,

      ///////// OB /////////
      output             OB_LED_RGB_D,

      ///////// QSPI /////////
      output             QSPI_FLASH_SCLK,
      inout    [ 3: 0]   QSPI_FLASH_DATA,
      output             QSPI_FLASH_CE_n,

      ///////// RISCV /////////
      input              RISCV_JTAG_TCK,
      input              RISCV_JTAG_TDI,
      output             RISCV_JTAG_TDO,
      input              RISCV_JTAG_TMS 

);



wire clk_32m5;
wire pll_32m5_locked;
pll_32m5 pll_32m5_inst (
/*input 	*/    .areset  (1'b0),
/*input 	*/    .inclk0  (MAX10_CLK1_50),
/*output	*/    .c0      (clk_32m5),
/*output	*/    .locked  (pll_32m5_locked),
);


wire clk_8m388;
wire pll_8m388_locked;
pll_8m388 pll_8m388_inst (
/*input 	*/    .areset  (1'b0),
/*input 	*/    .inclk0  (MAX10_CLK2_50),
/*output	*/    .c0      (clk_8m388),
/*output	*/    .locked  (pll_8m388_locked),
);
wire slowclk;
clkdivider slowclkgen(
/*input  wire  */    .clk     (clk_8m388),                // We use this clock divide to 32.768KHz
/*input  wire  */    .reset   (~pll_8m388_locked),

/*output wire  */    .clk_out (slowclk)
);

// generate reset_n
reg reset_n;
always @(posedge clk_8m388) 
begin
    if( KEY[0]  == 1'b0 || pll_32m5_locked == 1'b0  || pll_8m388_locked == 1'b0)  
	 begin
        reset_n <= 1'b0;
    end 
	 else 
	 begin
        reset_n <= 1'b1;
    end 
end


wire [31:0] gpio;
e203_soc e203_soc_inst(

/*input           */    .hfextclk           (clk_32m5),             
/*output          */    .hfxoscen           (),             

/*input           */    .lfextclk           (slowclk),             
/*output          */    .lfxoscen           (),             

/*input           */    .jtag_tck           (RISCV_JTAG_TCK),             
/*input           */    .jtag_tms           (RISCV_JTAG_TMS),             
/*input           */    .jtag_tdi           (RISCV_JTAG_TDI),             
/*output          */    .jtag_tdo           (RISCV_JTAG_TDO),             

/*input  [31: 0]  */    .gpio_i_ival        (gpio_i_ival),
/*output [31: 0]  */    .gpio_o_oval        (gpio_o_oval),
/*output [31: 0]  */    .gpio_o_oe          (gpio_o_oe),
/*output [31: 0]  */    .gpio_o_ie          (gpio_o_ie),
/*output [31: 0]  */    .gpio_o_pue         (),
/*output [31: 0]  */    .gpio_o_ds          (),              

/*output          */    .qspi_sck           (QSPI_FLASH_SCLK),             
/*output          */    .qspi_cs_0          (QSPI_FLASH_CE_n),
/*inout  [ 3: 0]  */    .qspi_dq            (QSPI_FLASH_DATA),

/*input           */    .aon_erst_n         (reset_n),           

/*input           */    .dbgmode0_n         (1'b1),           
/*input           */    .dbgmode1_n         (1'b1),
/*input           */    .dbgmode2_n         (1'b1),

/*input           */    .bootrom_n          (1'b1),            

/*input           */    .aon_pmu_dwakeup_n  (1'b1),    

/*output          */    .aon_pmu_padrst     (),       
/*output          */    .aon_pmu_vddpaden   (),
);

wire [31: 0]  gpio_i_ival;
wire [31: 0]  gpio_o_oval;
wire [31: 0]  gpio_o_oe;
wire [31: 0]  gpio_o_ie;


//uart, TMD_D[7]: UART_TX (fpga to PC), TMD_D[6]: UART_RX (pc to FPGA),
assign TMD_D[2]        = gpio_o_oe[17] ? gpio_o_oval[17] :1'bz;         
assign gpio_i_ival[16] = gpio_o_ie[16] & TMD_D[6];


// LEDs
assign LED[0] = gpio_o_oe[0] ? gpio_o_oval[0] : 1'bz;
assign LED[1] = gpio_o_oe[1] ? gpio_o_oval[1] : 1'bz;
assign LED[2] = gpio_o_oe[2] ? gpio_o_oval[2] : 1'bz;
assign LED[3] = gpio_o_oe[3] ? gpio_o_oval[3] : 1'bz;

// SWs
assign gpio_i_ival[4] = gpio_o_ie[4] & SW[0];
assign gpio_i_ival[5] = gpio_o_ie[5] & SW[1];
assign gpio_i_ival[6] = gpio_o_ie[6] & SW[2];
assign gpio_i_ival[7] = gpio_o_ie[7] & SW[3];

assign gpio_i_ival[8] = gpio_o_ie[8] & KEY[0];
assign gpio_i_ival[9] = gpio_o_ie[9] & KEY[1];


endmodule
