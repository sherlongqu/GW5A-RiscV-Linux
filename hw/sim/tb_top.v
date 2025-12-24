// -----------------------------------------------------------------------------
// tb_top.v - end-to-end smoke test for the GW5A SoC
//
// The block RAM is initialized with hw/rtl/firmware.hex (the prebuilt "hello"
// image).  The testbench releases reset, decodes the UART output at 115200 baud
// and checks that the firmware prints its uptime banner.
//
// Run from the hw/ directory:
//   iverilog -g2012 -o top.vvp sim/tb_top.v rtl/*.v
//   vvp top.vvp
// -----------------------------------------------------------------------------
`timescale 1ns / 1ps

module tb_top;

    localparam integer CLK_NS  = 20;          // 50 MHz
    localparam integer BIT_NS  = 434 * CLK_NS; // divisor used by the firmware
    localparam integer MAX_CH  = 32;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg debug_rst = 1'b0;
    reg jtag_tms = 1'b0;
    reg jtag_tdi = 1'b0;
    reg jtag_tck = 1'b0;
    wire jtag_tdo;
    wire tx_p;

    reg [7:0] captured [0:MAX_CH-1];
    integer   count = 0;
    integer   i;
    integer   errors = 0;
    reg [7:0] ch;
    reg       stop_bit;
    reg       found;
    reg       done = 1'b0;

    top dut (
        .clk       (clk),
        .rst       (rst),
        .debug_rst (debug_rst),
        .jtag_tms  (jtag_tms),
        .jtag_tdi  (jtag_tdi),
        .jtag_tdo  (jtag_tdo),
        .jtag_tck  (jtag_tck),
        .tx_p      (tx_p)
    );

    always #(CLK_NS / 2) clk = ~clk;

    task uart_read(output [7:0] data, output stop);
        integer b;
        begin
            @(negedge tx_p);        // start bit
            #(BIT_NS);              // move to the middle of data bit 0
            #(BIT_NS / 2);
            for (b = 0; b < 8; b = b + 1) begin
                data[b] = tx_p;
                #(BIT_NS);
            end
            stop = tx_p;            // middle of the stop bit
            #(BIT_NS / 2);          // end of the frame
        end
    endtask

    initial begin
        repeat (10) @(posedge clk);
        rst = 1'b0;

        while (count < MAX_CH && !done) begin
            uart_read(ch, stop_bit);
            if (stop_bit !== 1'b1) begin
                $display("FAIL: bad stop bit for byte %0d", count);
                errors = errors + 1;
            end
            captured[count] = ch;
            count = count + 1;
            if (ch == 8'h0A && count >= 20) begin
                // Stop after the uptime banner and the greeting.
                done = 1'b1;
            end
        end

        $write("UART output: ");
        for (i = 0; i < count; i = i + 1) begin
            if (captured[i] == 8'h0D) begin
                $write("\\r");
            end else if (captured[i] == 8'h0A) begin
                $write("\\n\n");
            end else if (captured[i] == 8'h00) begin
                $write("\\0");
            end else begin
                $write("%c", captured[i]);
            end
        end
        $write("\n");

        // The checked-in image starts with the uptime line; a freshly built
        // firmware may print a board banner first, so search the capture.
        found = 1'b0;
        for (i = 0; i + 6 < count; i = i + 1) begin
            if (captured[i]     === 8'h55 && // U
                captured[i + 1] === 8'h70 && // p
                captured[i + 2] === 8'h20 && // space
                captured[i + 3] === 8'h54 && // T
                captured[i + 4] === 8'h69 && // i
                captured[i + 5] === 8'h6D && // m
                captured[i + 6] === 8'h65) begin // e
                found = 1'b1;
            end
        end
        if (!found) begin
            $display("FAIL: missing uptime banner");
            errors = errors + 1;
        end

        if (errors == 0) begin
            $display("PASS: tb_top");
            $finish;
        end else begin
            $display("FAIL: tb_top (%0d errors)", errors);
            $fatal(1);
        end
    end

    initial begin
        #(5 * 1000 * 1000); // 5 ms guard
        $display("FAIL: simulation timeout");
        $fatal(1);
    end

endmodule
