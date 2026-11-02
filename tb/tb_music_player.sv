`timescale 1ns/1ps

module tb_music_player;
    localparam integer CLK_HZ = 8000;
    localparam integer SLOT = 2000;
    localparam integer LOOP = 80000;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst_n = 0;
    reg restart = 0;
    reg [1:0] track = 0;
    wire [4:0] note;
    wire gate;
    wire [5:0] step_index;
    wire loop_pulse;
    integer song, cycle, expected_step, position;
    integer first_pass [0:39];
    integer fingerprint [0:2];
    integer saw_rest, saw_sound;

    music_player #(.CLK_HZ(CLK_HZ)) dut (
        .clk(clk), .rst_n(rst_n), .restart(restart), .track(track),
        .note(note), .gate(gate), .step_index(step_index), .loop_pulse(loop_pulse)
    );

    task tick;
        begin @(posedge clk); #1; end
    endtask

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("tb_music_player.vcd");
            $dumpvars(0, tb_music_player);
        end
        #1;
        if (gate !== 0 || note !== 0) $fatal(1, "Reset must mute music");
        repeat (2) tick();
        @(negedge clk); rst_n = 1;
        for (song = 0; song < 3; song = song + 1) begin
            @(negedge clk); track = song; restart = 1;
            tick();
            if (step_index !== 0 || loop_pulse !== 0)
                $fatal(1, "Restart did not return to first slot");
            if (note !== ((song == 0) ? 1 : (song == 1) ? 6 : 8))
                $fatal(1, "Wrong opening note for track %0d", song);
            first_pass[0] = note;
            fingerprint[song] = note;
            saw_rest = 0;
            saw_sound = 0;
            @(negedge clk); restart = 0;
            for (cycle = 1; cycle <= 2 * LOOP; cycle = cycle + 1) begin
                tick();
                expected_step = (cycle / SLOT) % 40;
                position = cycle % SLOT;
                if (step_index !== expected_step)
                    $fatal(1, "Track %0d slot boundary at cycle %0d", song, cycle);
                if (loop_pulse !== ((cycle % LOOP) == 0))
                    $fatal(1, "Track %0d loop is not exactly 10 seconds", song);
                if (gate !== ((note != 0) && position < 1840))
                    $fatal(1, "Track %0d articulation/rest error at %0d", song, cycle);
                if (note > 15) $fatal(1, "Invalid note number");
                if (step_index == 39 && note !== 0)
                    $fatal(1, "Closing slot must be a rest");
                if (note == 0) saw_rest = 1;
                if (gate) saw_sound = 1;
                if (position == 0) begin
                    if (cycle < LOOP) begin
                        first_pass[expected_step] = note;
                        fingerprint[song] = fingerprint[song] + (expected_step + 1) * note;
                    end else if (note !== first_pass[expected_step]) begin
                        $fatal(1, "Track %0d changed between loops", song);
                    end
                end
            end
            if (!saw_rest || !saw_sound) $fatal(1, "Track must contain sound and rests");
            repeat (37) tick();
            @(negedge clk); restart = 1;
            tick();
            if (step_index !== 0 || !gate || loop_pulse)
                $fatal(1, "Mid-slot restart failed");
            @(negedge clk); restart = 0;
            repeat (SLOT-1) tick();
            if (step_index !== 0) $fatal(1, "Restart preserved old slot time");
            tick();
            if (step_index !== 1) $fatal(1, "Restart lost one clock");
        end
        if (fingerprint[0] == fingerprint[1] || fingerprint[0] == fingerprint[2] ||
            fingerprint[1] == fingerprint[2]) $fatal(1, "Tracks are not distinct");
        @(negedge clk); rst_n = 0;
        #1;
        if (gate !== 0 || note !== 0 || step_index !== 0 || loop_pulse !== 0)
            $fatal(1, "Asynchronous reset failed");
        $display("PASS tb_music_player: three tracks, two exact 10-second loops each, rests and restart");
        $finish;
    end

    initial begin
        #6000000;
        $fatal(1, "Timeout");
    end
endmodule
