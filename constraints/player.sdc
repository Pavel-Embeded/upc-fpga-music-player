create_clock -name clk50 -period 20.000 [get_ports {clk}]

# 只排除板外异步输入到首级采样器的路径，级间路径照常检查。
set key0_first [get_regs {keys[0]$u_key/sync_ff[0]}]
set key1_first [get_regs {keys[1]$u_key/sync_ff[0]}]
set key2_first [get_regs {keys[2]$u_key/sync_ff[0]}]
set reset_stages [get_regs {u_reset/sync_ff[0] u_reset/sync_ff[1]}]
if {[llength $key0_first] != 1 || [llength $key1_first] != 1 ||
    [llength $key2_first] != 1 || [llength $reset_stages] != 2} {
    error "Synchronizer timing exception did not match the expected registers"
}
puts "ASYNC_EXCEPTION_COUNTS: key0=1 key1=1 key2=1 reset=2"
set_false_path -from [get_ports {key_n[0]}] -to $key0_first
set_false_path -from [get_ports {key_n[1]}] -to $key1_first
set_false_path -from [get_ports {key_n[2]}] -to $key2_first
set_false_path -from [get_ports {reset_n}] -to $reset_stages
