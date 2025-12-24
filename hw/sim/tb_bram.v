// -----------------------------------------------------------------------------
// tb_bram.v - self-checking testbench for the byte-enable block RAM
//
// Checks word writes, individual byte lanes and the write-enable gate.  The RAM
// is instantiated without an initialization file so the test is deterministic.
// -----------------------------------------------------------------------------
`timescale 1ns / 1ps

module tb_bram;

    localparam integer WORDS  = 16;
    localparam integer ADDR_W = 4;

    reg              clk = 1'b0;
    reg  [ADDR_W-1:0] addr = {ADDR_W{1'b0}};
    reg  [31:0]      wdata = 32'd0;
    reg  [3:0]       wem = 4'd0;
    reg              we = 1'b0;
    wire [31:0]      rdata;

    integer errors = 0;

    bram #(
        .WORDS     (WORDS),
        .ADDR_W    (ADDR_W),
        .INIT_FILE ("")
    ) dut (
        .clk   (clk),
        .addr  (addr),
        .wdata (wdata),
        .wem   (wem),
        .we    (we),
        .rdata (rdata)
    );

    always #5 clk = ~clk;

    task write_word(input [ADDR_W-1:0] a, input [31:0] data, input [3:0] mask);
        begin
            @(negedge clk);
            addr  = a;
            wdata = data;
            wem   = mask;
            we    = 1'b1;
            @(negedge clk);
            we    = 1'b0;
            wem   = 4'd0;
        end
    endtask

    task read_word(input [ADDR_W-1:0] a, output [31:0] data);
        begin
            @(negedge clk);
            addr = a;
            @(posedge clk);
            #1 data = rdata;
        end
    endtask

    task check_word(input [ADDR_W-1:0] a, input [31:0] expected, input [255:0] name);
        reg [31:0] actual;
        begin
            read_word(a, actual);
            if (actual !== expected) begin
                $display("FAIL: %0s: got 0x%08x expected 0x%08x", name, actual, expected);
                errors = errors + 1;
            end else begin
                $display("ok:   %0s = 0x%08x", name, actual);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_bram.vcd");
        $dumpvars(0, tb_bram);

        repeat (2) @(negedge clk);

        write_word(4'd0, 32'h1122_3344, 4'b1111);
        check_word(4'd0, 32'h1122_3344, "word write");

        write_word(4'd0, 32'h0000_AA00, 4'b0010);
        check_word(4'd0, 32'h1122_AA44, "byte lane 1");

        write_word(4'd0, 32'hBB00_0000, 4'b1000);
        check_word(4'd0, 32'hBB22_AA44, "byte lane 3");

        write_word(4'd0, 32'h00CC_00DD, 4'b0101);
        check_word(4'd0, 32'hBBCC_AADD, "byte lanes 0 and 2");

        write_word(4'd1, 32'hDEAD_BEEF, 4'b1111);
        check_word(4'd1, 32'hDEAD_BEEF, "second word");

        @(negedge clk);
        addr  = 4'd1;
        wdata = 32'h0000_0000;
        wem   = 4'b1111;
        we    = 1'b0;
        @(negedge clk);
        check_word(4'd1, 32'hDEAD_BEEF, "write disabled");

        if (errors == 0) begin
            $display("PASS: tb_bram");
            $finish;
        end else begin
            $display("FAIL: tb_bram (%0d errors)", errors);
            $fatal(1);
        end
    end

endmodule
