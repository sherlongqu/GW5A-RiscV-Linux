`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// top.v - GW5A-25 board top level
//
// Instantiates the VexRiscv SoC and the two simple byte-bus peripherals.
// Pin assignments live in hw/constraints/gw5a.cst and the clock constraints in
// hw/constraints/gw5a.sdc.
// -----------------------------------------------------------------------------
`default_nettype none

module top (
    input  wire clk,
    input  wire rst,
    input  wire debug_rst,

    input  wire jtag_tms,
    input  wire jtag_tdi,
    output wire jtag_tdo,
    input  wire jtag_tck,

    output wire tx_p
);

    wire       ndmreset;
    wire       sys_rst;
    wire [9:0] ext_adr;
    wire [7:0] ext_do;
    reg  [7:0] ext_di;
    wire       ext_oe;

    assign sys_rst = rst || ndmreset;

    // Byte-bus address decode.  Only the low 10 bits of the external address
    // are visible on the bus; the upper bits are the 0x8000_0000 select.
    wire timer_sel = (ext_adr <= 10'h007);
    wire uart_sel  = (ext_adr >= 10'h010) && (ext_adr <= 10'h013);

    wire timer_we = ext_oe && timer_sel;
    wire uart_we  = ext_oe && uart_sel;

    wire [7:0] timer_dout;
    wire [7:0] uart_dout;
    wire       uart_busy;

    always @(*) begin
        if (timer_sel) begin
            ext_di = timer_dout;
        end else if (uart_sel) begin
            ext_di = uart_dout;
        end else begin
            ext_di = 8'h00;
        end
    end

    soc cpu (
        .clk        (clk),
        .reset      (sys_rst),
        .debugReset (debug_rst),
        .ndmreset   (ndmreset),

        .jtag_tms   (jtag_tms),
        .jtag_tdi   (jtag_tdi),
        .jtag_tdo   (jtag_tdo),
        .jtag_tck   (jtag_tck),

        .ext_adr    (ext_adr),
        .ext_do     (ext_do),
        .ext_di     (ext_di),
        .ext_oe     (ext_oe)
    );

    timer timer (
        .clk   (clk),
        .rst   (sys_rst),
        .adr   (ext_adr[2:0]),
        .din   (ext_do),
        .dout  (timer_dout),
        .wr_en (timer_we)
    );

    uart_tx uart (
        .clk     (clk),
        .rst     (sys_rst),
        .adr     (ext_adr[1:0]),
        .din     (ext_do),
        .wr_en   (uart_we),
        .tx_busy (uart_busy),
        .tx_p    (tx_p)
    );

    assign uart_dout = (ext_adr[1:0] == 2'b11) ? {7'b0, uart_busy} : 8'h00;

endmodule

`default_nettype wire
