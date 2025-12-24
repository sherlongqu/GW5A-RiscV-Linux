// -----------------------------------------------------------------------------
// tb_timer.v - self-checking testbench for the prescaled timer
//
// Run with:
//   iverilog -g2012 -o tb_timer.vvp hw/sim/tb_timer.v hw/rtl/timer.v
//   vvp tb_timer.vvp
// -----------------------------------------------------------------------------
`timescale 1ns / 1ps

module tb_timer;

    reg        clk = 1'b0;
    reg        rst = 1'b1;
    reg        wr_en = 1'b0;
    reg  [2:0] adr = 3'd0;
    reg  [7:0] din = 8'd0;
    wire [7:0] dout;

    integer errors = 0;

    timer #(
        .DEFAULT_PRESCALER(16'd0)
    ) dut (
        .clk   (clk),
        .rst   (rst),
        .adr   (adr),
        .din   (din),
        .dout  (dout),
        .wr_en (wr_en)
    );

    always #5 clk = ~clk;

    task write_reg(input [2:0] a, input [7:0] d);
        begin
            @(negedge clk);
            adr   = a;
            din   = d;
            wr_en = 1'b1;
            @(negedge clk);
            wr_en = 1'b0;
        end
    endtask

    task read_reg(input [2:0] a, output [7:0] d);
        begin
            @(negedge clk);
            adr = a;
            #1 d = dout;
        end
    endtask

    task read_word(output [31:0] value);
        integer i;
        reg [7:0] b;
        begin
            value = 32'd0;
            for (i = 0; i < 4; i = i + 1) begin
                read_reg(i[2:0], b);
                value = value | ({24'd0, b} << (8 * i));
            end
        end
    endtask

    task check_equal(input [31:0] got, input [31:0] expected, input [255:0] name);
        begin
            if (got !== expected) begin
                $display("FAIL: %0s: got 0x%08x expected 0x%08x", name, got, expected);
                errors = errors + 1;
            end else begin
                $display("ok:   %0s = 0x%08x", name, got);
            end
        end
    endtask

    task check_range(input [31:0] got, input [31:0] lo, input [31:0] hi, input [255:0] name);
        begin
            if (got < lo || got > hi) begin
                $display("FAIL: %0s: got %0d, expected %0d..%0d", name, got, lo, hi);
                errors = errors + 1;
            end else begin
                $display("ok:   %0s = %0d", name, got);
            end
        end
    endtask

    integer i;
    reg [31:0] first;
    reg [31:0] second;
    reg [31:0] latched_a;
    reg [31:0] latched_b;

    initial begin
        $dumpfile("tb_timer.vcd");
        $dumpvars(0, tb_timer);

        repeat (4) @(negedge clk);
        rst = 1'b0;
        repeat (2) @(negedge clk);

        // Prescaler of 3 divides the 10 ns clock by four.
        write_reg(3'd6, 8'd3);
        write_reg(3'd7, 8'd0);
        write_reg(3'd4, 8'd1); // reset the counter

        repeat (40) @(negedge clk);
        write_reg(3'd5, 8'd1); // latch the snapshot
        read_word(first);
        check_range(first, 32'd8, 32'd12, "prescaler /4 after 40 cycles");

        repeat (40) @(negedge clk);
        write_reg(3'd5, 8'd1);
        read_word(second);
        check_range(second - first, 32'd8, 32'd12, "counter advance");

        // A latched snapshot must not change while the counter keeps running.
        write_reg(3'd5, 8'd1);
        read_word(latched_a);
        repeat (25) @(negedge clk);
        read_word(latched_b);
        check_equal(latched_b, latched_a, "snapshot is stable");

        // A zero prescaler advances on every clock.
        write_reg(3'd6, 8'd0);
        write_reg(3'd7, 8'd0);
        write_reg(3'd4, 8'd1);
        repeat (100) @(negedge clk);
        write_reg(3'd5, 8'd1);
        read_word(first);
        check_range(first, 32'd95, 32'd105, "prescaler bypass");

        // Reset must clear the counter.
        write_reg(3'd4, 8'd1);
        write_reg(3'd5, 8'd1);
        read_word(first);
        check_range(first, 32'd0, 32'd2, "reset clears counter");

        if (errors == 0) begin
            $display("PASS: tb_timer");
            $finish;
        end else begin
            $display("FAIL: tb_timer (%0d errors)", errors);
            $fatal(1);
        end
    end

endmodule
