// -----------------------------------------------------------------------------
// tb_uart_tx.v - self-checking testbench for the 8N1 UART transmitter
//
// The DUT is configured with a divisor of four clocks per bit, then asked to
// send 0xA5.  The transmitter output is sampled in the middle of every bit and
// compared against the expected start/data/stop sequence.
// -----------------------------------------------------------------------------
`timescale 1ns / 1ps

module tb_uart_tx;

    localparam [15:0] DIVISOR = 16'd4;

    reg        clk = 1'b0;
    reg        rst = 1'b1;
    reg        wr_en = 1'b0;
    reg  [1:0] adr = 2'd0;
    reg  [7:0] din = 8'd0;
    wire       tx_busy;
    wire       tx_p;

    localparam integer BIT_NS = DIVISOR * 10;

    integer errors = 0;
    integer i;
    time start_time;
    reg [7:0] expected;
    reg [7:0] sampled;

    uart_tx #(
        .DEFAULT_DIVISOR(DIVISOR)
    ) dut (
        .clk     (clk),
        .rst     (rst),
        .adr     (adr),
        .din     (din),
        .wr_en   (wr_en),
        .tx_busy (tx_busy),
        .tx_p    (tx_p)
    );

    always #5 clk = ~clk;

    task write_reg(input [1:0] a, input [7:0] d);
        begin
            @(negedge clk);
            adr   = a;
            din   = d;
            wr_en = 1'b1;
            @(negedge clk);
            wr_en = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("tb_uart_tx.vcd");
        $dumpvars(0, tb_uart_tx);

        repeat (4) @(negedge clk);
        rst = 1'b0;
        repeat (2) @(negedge clk);

        // Divisor 4: one bit per 40 ns.
        write_reg(2'd0, DIVISOR[7:0]);
        write_reg(2'd1, DIVISOR[15:8]);

        // Wait for the line to be idle before sending.
        while (tx_p !== 1'b1) @(negedge clk);
        if (tx_busy !== 1'b0) begin
            $display("FAIL: transmitter busy while idle");
            errors = errors + 1;
        end

        expected = 8'hA5;

        // Drive the data register manually so that the start edge can be
        // captured before the write task returns.
        @(negedge clk);
        adr   = 2'd2;
        din   = expected;
        wr_en = 1'b1;
        @(negedge tx_p); // start bit is asserted on the following posedge
        start_time = $time;
        @(negedge clk);
        wr_en = 1'b0;

        if (tx_busy !== 1'b1) begin
            $display("FAIL: tx_busy not asserted during start bit");
            errors = errors + 1;
        end
        $display("ok:   start bit detected at %0t", start_time);

        // The bit period is DIVISOR * 10 ns.  Wait until the middle of the
        // first data bit, then sample every bit period.
        #(BIT_NS + BIT_NS / 2 - 5);
        for (i = 0; i < 8; i = i + 1) begin
            sampled[i] = tx_p;
            #(BIT_NS);
        end
        if (sampled !== expected) begin
            $display("FAIL: data byte: got 0x%02x expected 0x%02x", sampled, expected);
            errors = errors + 1;
        end else begin
            $display("ok:   data byte 0x%02x", sampled);
        end

        // We are now in the middle of the stop bit.
        if (tx_p !== 1'b1) begin
            $display("FAIL: stop bit is not high");
            errors = errors + 1;
        end else begin
            $display("ok:   stop bit");
        end

        repeat (DIVISOR * 2) @(posedge clk);
        if (tx_busy !== 1'b0) begin
            $display("FAIL: transmitter did not return to idle");
            errors = errors + 1;
        end else begin
            $display("ok:   back to idle");
        end

        if (errors == 0) begin
            $display("PASS: tb_uart_tx");
            $finish;
        end else begin
            $display("FAIL: tb_uart_tx (%0d errors)", errors);
            $fatal(1);
        end
    end

endmodule
