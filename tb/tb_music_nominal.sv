`timescale 1ns/1ps

module tb_music_nominal;
    reg clk = 0;
    always #10 clk = ~clk;
    reg rst_n = 0;
    reg restart = 0;
    reg [1:0] track = 0;
    wire [4:0] note;
    wire gate;
    wire [5:0] step_index;
    wire loop_pulse;
    integer slot;
    reg [4:0] old_note;

    music_player dut (
        .clk(clk), .rst_n(rst_n), .restart(restart), .track(track),
        .note(note), .gate(gate), .step_index(step_index), .loop_pulse(loop_pulse)
    );

    task tick;
        begin @(posedge clk); #1; end
    endtask

    // 白盒边界测试：直接定位计数器，未逐拍运行完整10秒。
    task seek;
        input integer index;
        input integer count;
        begin
            @(negedge clk);
            dut.step_index = index;
            dut.slot_count = count;
            #1;
        end
    endtask

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("tb_music_nominal.vcd");
            $dumpvars(0, tb_music_nominal);
        end
        if (dut.CLK_HZ != 50000000 || dut.SLOT_CYCLES != 12500000 ||
            dut.GAP_CYCLES != 1000000 || 40 * dut.SLOT_CYCLES != 500000000)
            $fatal(1, "50 MHz timing constants do not represent 250 ms, 20 ms and 10 s");
        repeat (2) tick();
        @(negedge clk); rst_n = 1;
        seek(0, 11499999);
        if (!gate || note !== 1) $fatal(1, "Articulation ended too early");
        tick();
        if (gate || step_index !== 0) $fatal(1, "20 ms silence did not begin at clock 11500000");

        for (slot = 0; slot < 40; slot = slot + 1) begin
            seek(slot, 12499998);
            old_note = note;
            if (gate) $fatal(1, "The last two clocks of every slot must be silent");
            tick();
            if (step_index !== slot || note !== old_note || loop_pulse)
                $fatal(1, "Slot %0d ended one clock early", slot);
            tick();
            if (step_index !== ((slot + 1) % 40) || dut.slot_count !== 0 ||
                loop_pulse !== (slot == 39))
                $fatal(1, "50 MHz slot/loop boundary failed for slot %0d", slot);
            tick();
            if (loop_pulse) $fatal(1, "Loop pulse lasted more than one clock");
        end

        seek(39, 12499999);
        restart = 1;
        track = 1;
        tick();
        if (step_index !== 0 || dut.slot_count !== 0 || loop_pulse || note !== 6 || !gate)
            $fatal(1, "Restart must take priority over the last loop clock");
        @(negedge clk); restart = 0;
        tick();
        if (dut.slot_count !== 1 || loop_pulse) $fatal(1, "Restart phase is off by one clock");

        seek(39, 12499999);
        #1; rst_n = 0; #1;
        if (step_index !== 0 || dut.slot_count !== 0 || loop_pulse || note !== 0 || gate)
            $fatal(1, "Asynchronous reset failed at the loop boundary");
        @(negedge clk); track = 0; rst_n = 1;
        tick();
        if (note !== 1 || !gate || dut.slot_count !== 1)
            $fatal(1, "Reset release did not begin the opening note");
        $display("PASS tb_music_nominal: default 50 MHz constants and short white-box boundary windows; not a full 10-second run");
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "Timeout");
    end
endmodule
