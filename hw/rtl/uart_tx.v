`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// uart_tx.v - minimal 8N1 UART transmitter
//
// Register map (byte offsets from the UART base address):
//   0x00        write  baud divisor[7:0]
//   0x01        write  baud divisor[15:8]
//   0x02        write  transmit data (ignored while the transmitter is busy)
//   0x03        read   {7'b0, busy}
//
// The bit period is `divisor` system clock cycles.  With a 50 MHz clock a
// divisor of 434 gives 115_207 baud, which is within 0.01 % of 115_200 baud.
// The start bit is generated immediately when a byte is written; the counter
// is restarted at that point so the start bit always has a full bit period.
// -----------------------------------------------------------------------------
`default_nettype none

module uart_tx #(
    parameter [15:0] DEFAULT_DIVISOR = 16'd434
) (
    input  wire       clk,
    input  wire       rst,
    input  wire [1:0] adr,
    input  wire [7:0] din,
    input  wire       wr_en,
    output wire       tx_busy,
    output reg        tx_p
);

    localparam [1:0] STATE_IDLE  = 2'd0;
    localparam [1:0] STATE_START = 2'd1;
    localparam [1:0] STATE_DATA  = 2'd2;
    localparam [1:0] STATE_STOP  = 2'd3;

    reg [15:0] divisor;
    reg [15:0] tick_cnt;
    reg [7:0]  shifter;
    reg [2:0]  bit_idx;
    reg [1:0]  state;

    // The tick is asserted for one cycle at the end of each bit period.  A
    // zero divisor degenerates to one bit per clock, which is still useful for
    // simulation and for very slow clocks.
    wire tick = (divisor == 16'd0) || (tick_cnt >= divisor - 16'd1);

    always @(posedge clk) begin
        if (rst) begin
            divisor   <= DEFAULT_DIVISOR;
            tick_cnt  <= 16'd0;
            shifter   <= 8'd0;
            bit_idx   <= 3'd0;
            state     <= STATE_IDLE;
            tx_p      <= 1'b1;
        end else begin
            if (tick) begin
                tick_cnt <= 16'd0;
            end else begin
                tick_cnt <= tick_cnt + 16'd1;
            end

            if (wr_en) begin
                case (adr)
                    2'b00: divisor[7:0]  <= din;
                    2'b01: divisor[15:8] <= din;
                    default: ; // data writes are handled by the state machine
                endcase
            end

            case (state)
                STATE_IDLE: begin
                    tx_p <= 1'b1;
                    if (wr_en && adr == 2'b10) begin
                        shifter  <= din;
                        bit_idx  <= 3'd0;
                        tick_cnt <= 16'd0;
                        tx_p     <= 1'b0; // start bit
                        state    <= STATE_START;
                    end
                end

                STATE_START: begin
                    if (tick) begin
                        tx_p    <= shifter[0];
                        bit_idx <= 3'd0;
                        state   <= STATE_DATA;
                    end
                end

                STATE_DATA: begin
                    if (tick) begin
                        if (bit_idx == 3'd7) begin
                            tx_p  <= 1'b1; // stop bit
                            state <= STATE_STOP;
                        end else begin
                            bit_idx <= bit_idx + 3'd1;
                            tx_p    <= shifter[bit_idx + 3'd1];
                        end
                    end
                end

                STATE_STOP: begin
                    if (tick) begin
                        tx_p  <= 1'b1;
                        state <= STATE_IDLE;
                    end
                end

                default: begin
                    tx_p  <= 1'b1;
                    state <= STATE_IDLE;
                end
            endcase
        end
    end

    assign tx_busy = (state != STATE_IDLE);

endmodule

`default_nettype wire
