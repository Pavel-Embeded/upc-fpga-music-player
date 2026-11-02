if {[catch {
    set root $env(DIGITAL_BOARD_ROOT)
    set mode $env(DIGITAL_BOARD_OPERATION)
    set cable $env(DIGITAL_BOARD_CABLE)
    set bit [file join $root release student_music_top.bit]
    set mask [file join $root release student_music_top.bmk]
    set status_svf [file join $root tools check_done_eg4x20.svf]
    if {![file exists $bit] || ![file exists $mask]} {error "Missing bitstream or readback mask"}
    connect_cable -allink
    list_cable
    set device [string trim [read_device_id -cable $cable]]
    if {![string equal -nocase $device "EG4X20"]} {error "Unexpected device: $device"}
    if {$mode eq "Program"} {
        download -bit $bit -mode jtag -cable $cable
    } elseif {$mode eq "Verify"} {
        download -bit $bit -mode x_rdbk -cable $cable
    } elseif {$mode eq "Flash"} {
        puts "FLASH_PROGRAM_BEGIN"
        download -bit $bit -mode program_spi -v -cable $cable
        puts "FLASH_PROGRAM_PASS"
        download -bit $bit -mode verify_spi -cable $cable
        puts "FLASH_VERIFY_PASS"
        download -bit $bit -mode refresh -cable $cable
        puts "FLASH_RELOAD_PASS"
    } elseif {$mode eq "VerifyFlash"} {
        download -bit $bit -mode verify_spi -cable $cable
    } elseif {$mode eq "Refresh"} {
        download -bit $bit -mode refresh -cable $cable
    } elseif {$mode ne "Status"} {
        error "Unsupported operation: $mode"
    }
    program_svf -svf $status_svf -cable $cable
    puts "BOARD_${mode}_PASS"
} result]} {
    puts stderr "BOARD_OPERATION_FAILED: $result"
    exit 1
}
exit
