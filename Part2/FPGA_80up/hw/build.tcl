# In a new, short, writable build directory run vivado -mode batch -source ../hw/build.tcl
set src [file dirname [string map {\\ /} [info script]]]
puts "Source $src (build directory [pwd])"
if {[file exists prj]} {error "Use a fresh build folder. The prj directory already exists."}
set target [lindex [get_board_parts -quiet tul.com.tw:pynq-z2:part0:*] end]
if {$target eq ""} {error "PYNQ-Z2 board files are required."}
create_project cam prj -part xc7z020clg400-1
set_property board_part $target [current_project]
add_files -norecurse [file join $src ccdpp_dct.v]
update_compile_order -fileset sources_1
create_bd_design digcam
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0]
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable"} $ps
set_property -dict [list CONFIG.PCW_USE_M_AXI_GP0 {1} CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100}] $ps
set ip [create_bd_cell -type module -reference ccdpp_dct ccdpp_dct_0]
puts "CCDPP_DCT interfaces [get_bd_intf_pins -of_objects $ip]"
set pc [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_protocol_converter:2.1 pc]
set_property -dict [list CONFIG.SI_PROTOCOL {AXI3} CONFIG.MI_PROTOCOL {AXI4LITE}] $pc
set rst [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst]
set one [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 one]
connect_bd_net [get_bd_pins one/dout] [get_bd_pins rst/dcm_locked]
connect_bd_intf_net [get_bd_intf_pins processing_system7_0/M_AXI_GP0] [get_bd_intf_pins pc/S_AXI]
connect_bd_intf_net [get_bd_intf_pins pc/M_AXI] [get_bd_intf_pins ccdpp_dct_0/s_axi]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] [get_bd_pins processing_system7_0/M_AXI_GP0_ACLK] [get_bd_pins pc/aclk] [get_bd_pins ccdpp_dct_0/aclk] [get_bd_pins rst/slowest_sync_clk]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_RESET0_N] [get_bd_pins rst/ext_reset_in]
connect_bd_net [get_bd_pins rst/peripheral_aresetn] [get_bd_pins pc/aresetn] [get_bd_pins ccdpp_dct_0/aresetn]
set seg [get_bd_addr_segs -of_objects [get_bd_intf_pins ccdpp_dct_0/s_axi]]
puts "CCDPP_DCT segment $seg"
assign_bd_address -offset 0x40000000 -range 4K -target_address_space [get_bd_addr_spaces processing_system7_0/Data] $seg
validate_bd_design
if {[get_property CONFIG.C_EXT_RESET_HIGH $rst] ne "0"} {error "Expected active-low reset."}
save_bd_design
set bd [get_files digcam.bd]
set_property synth_checkpoint_mode None $bd
generate_target all $bd
add_files -norecurse [make_wrapper -files $bd -top]
set_property top digcam_wrapper [current_fileset]
update_compile_order -fileset sources_1
if {[file exists [file join $src ../sim/tb_dct.sv]]} {
    foreach f {tb_dct.sv image.mem reference.mem} {
        add_files -fileset sim_1 -norecurse [file join $src ../sim $f]
    }
    set_property top tb_dct [get_filesets sim_1]
    set_property xsim.simulate.runtime all [get_filesets sim_1]
}
launch_runs impl_1 -to_step write_bitstream -jobs 2
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {error "Build failed. Check prj/cam.runs/ logs."}
open_run impl_1
report_timing_summary -file timing.rpt
report_utilization -file utilization.rpt
report_utilization -hierarchical -file hierarchy.rpt
report_drc -file drc.rpt
if {[get_property SLACK [get_timing_paths -delay_type max -max_paths 1]] < 0 || [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]] < 0} {error "Timing failed."}
set hwh [lindex [glob -nocomplain prj/cam.*/sources_1/bd/digcam/hw_handoff/digcam.hwh] 0]
if {$hwh eq ""} {error "Find digcam.hwh in the project and pair with digcam_wrapper.bit."}
file copy $hwh digcam.hwh
file copy prj/cam.runs/impl_1/digcam_wrapper.bit digcam.bit
puts "BUILD PASS: copy both digcam.hwh and digcam.bit to board/"
