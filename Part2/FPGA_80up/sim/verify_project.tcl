open_project prj/cam.xpr
puts "Opened [current_project], top = [get_property top [get_filesets sim_1]]"
open_bd_design [get_files digcam.bd]
validate_bd_design
puts "BD OK [get_bd_cells]"
launch_simulation -mode behavioral
close_sim
close_project
