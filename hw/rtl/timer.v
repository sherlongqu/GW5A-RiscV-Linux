`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// timer.v - 32-bit prescaled timer with a latched snapshot register
//
// Register map (byte offsets from the timer base address):
//   0x00..0x03  read   snapshot[7:0], [15:8], [23:16], [31:24]
//   0x04        write  any value resets the counter and the prescaler phase
//   0x05        write  any value latches the current counter into the snapshot
//   0x06        write  prescaler[7:0]
//   0x07        write  prescaler[15:8]
//
// The counter advances once every (prescaler + 1) system clock cycles.  A
// prescaler of 49_999 therefore produces a 1 ms tick with a 50 MHz clock.
// Reads always return the snapshot register so that the four bytes of a
// 32-bit value are coherent even while the counter keeps running.
// -----------------------------------------------------------------------------
`default_nettype none

module timer #(
    parameter [15:0] DEFAULT_PRESCALER = 16'd0
) (
    input  wire       clk,
    input  wire       rst,
    input  wire [2:0] adr,
    input  wire [7:0] din,
    output reg  [7:0] dout,
    input  wire       wr_en
);

    reg [15:0] prescaler;
    reg [15:0] prescaler_cnt;
    reg [31:0] counter;
    reg [31:0] snapshot;

    // A tick is generated on the last cycle of the prescaler period.  The
    // comparison is >= so that a zero prescaler still advances every cycle.
    wire tick = (prescaler_cnt >= prescaler);

    always @(posedge clk) begin
        if (rst) begin
            prescaler     <= DEFAULT_PRESCALER;
            prescaler_cnt <= 16'd0;
            counter       <= 32'd0;
            snapshot      <= 32'd0;
        end else begin
            if (tick) begin
                prescaler_cnt <= 16'd0;
                counter       <= counter + 32'd1;
            end else begin
                prescaler_cnt <= prescaler_cnt + 16'd1;
            end

            if (wr_en && adr[2]) begin
                case (adr[1:0])
                    2'b00: begin
                        counter       <= 32'd0;
                        prescaler_cnt <= 16'd0;
                    end
                    2'b01: snapshot <= counter;
                    2'b10: prescaler[7:0]  <= din;
                    2'b11: prescaler[15:8] <= din;
                endcase
            end
        end
    end

    // Byte lanes of the snapshot register.  Writes to the upper half of the
    // address window (0x04..0x07) do not change the read multiplexer.
    always @(*) begin
        case (adr[1:0])
            2'b00: dout = snapshot[7:0];
            2'b01: dout = snapshot[15:8];
            2'b10: dout = snapshot[23:16];
            2'b11: dout = snapshot[31:24];
        endcase
    end

endmodule

`default_nettype wire
