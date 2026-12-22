module tb;
    bit clk, rst, in_valid, last, out_ready;
    logic signed [7:0] a, b;
    logic in_ready, out_valid;
    logic signed [31:0] result;
    dot_stream dut (.*);

    // Mirror the FIFO transfers with a software queue.
    logic [16:0] words[$];
    int expected[$];
    int partial, accepted, checked, stalled, replaced, flushed;
    bit holding;
    int held;
    task automatic tick;
        #1;
        if (rst) begin
            flushed += expected.size();
            words.delete();
            expected.delete();
            partial = 0;
            holding = 0;
        end else begin
            if (dut.valid != (words.size()!=0)) $fatal(1,"FIFO valid");
            if (dut.valid && dut.head !== words[0]) $fatal(1,"FIFO order");
            if (in_ready != (words.size()<5 || dut.ready)) $fatal(1,"FIFO ready");
            if (words.size()==5 && in_ready && in_valid) replaced++;
            if (holding && (!out_valid || held !== result)) $fatal(1,"unstable result");
            holding = out_valid && !out_ready;
            held = result;
            if (holding) stalled++;
            if (out_valid) begin
                if (expected.size()==0 || result !== expected[0]) $fatal(1,"dot product");
                if (out_ready) begin
                    void'(expected.pop_front());
                    checked++;
                end
            end
            if (dut.valid && dut.ready) void'(words.pop_front());
            if (in_valid && in_ready) begin
                words.push_back({last,a,b});
                accepted++;
                partial += int'(a) * int'(b);
                if (last) begin
                    expected.push_back(partial);
                    partial = 0;
                end
            end
        end
        #1 clk = 1;
        #1 clk = 0;
    endtask

    bit retry;
    initial begin
        rst = 1;
        tick();
        rst = 0;
        in_valid = 1;
        last = 1;
        a = -128;
        b = -128;
        repeat (6) tick();
        if (in_ready || result != 16384) $fatal(1,"full or signed minimum");
        out_ready = 1;
        b = 127;
        tick();
        rst = 1;
        tick();
        rst = 0;
        repeat (20000) begin
            if (!retry) begin
                in_valid = $urandom_range(3)!=0;
                last = $urandom_range(3)==0;
                a = 8'($urandom);
                b = 8'($urandom);
            end
            out_ready = $urandom_range(3)==0;
            #1;
            retry = in_valid && !in_ready;
            tick();
        end
        out_ready = 1;
        if (retry) tick();
        in_valid = 1;
        last = 1;
        a = 0;
        b = 0;
        tick();
        in_valid = 0;
        repeat (10) tick();
        if (words.size()!=0 || expected.size()!=0 || out_valid) $fatal(1,"drain");
        if (replaced==0 || stalled==0 || checked<1000) $fatal(1,"coverage");
        $display("PASS pairs=%0d results=%0d stalled_cycles=%0d full_swaps=%0d flushed=%0d",
                 accepted,checked,stalled,replaced,flushed);
        $finish;
    end
endmodule
