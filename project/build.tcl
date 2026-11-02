if {[catch {
set project_dir [file dirname [file normalize [info script]]]
set repo_dir [file dirname $project_dir]
set out_dir [file join $repo_dir build td]
file mkdir $out_dir
cd $out_dir

import_device eagle_20.db -package EG4X20BG256
set_param gate pack_seq_in_io off
set rtl_files [glob [file join $repo_dir rtl *.v]]
puts "PROJECT_ROOT: $repo_dir"
puts "RTL_FILES: $rtl_files"
read_hdl -file $rtl_files -top student_music_top
read_adc [file join $repo_dir constraints player.adc]
optimize_rtl
read_sdc [file join $repo_dir constraints player.sdc]
optimize_gate
legalize_phy_inst
read_sdc [file join $repo_dir constraints player.sdc]
report_area -file gate.area
export_db gate.db
place
update_timing -mode manhattan
report_timing_summary -file place.timing
route
update_timing -mode final
report_area -io_info -file implementation.area
report_timing_status -file implementation.status
report_timing_summary -file implementation.timing
report_clock_summary -file clocks.txt
export_db implementation.db
bitgen -bit student_music_top.bit -gen_mask
puts "BUILD_COMPLETE: $out_dir"
} build_error]} {
    puts stderr "BUILD_FAILED: $build_error"
    exit 1
}
exit
