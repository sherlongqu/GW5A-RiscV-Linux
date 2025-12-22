`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// soc.v - VexRiscv core plus instruction/data bus arbitration and decoding
//
// Address map:
//   0x0000_0000 - 0x0000_3FFF  16 KiB block RAM (instructions and data)
//   0x8000_0000 - 0x8000_03FF  external byte bus (timer, UART, ...)
//
// The VexRiscv configuration uses the simple instruction and data buses.  The
// external bus has no handshake: the address is registered on the first data
// access and the peripheral must present its byte on the following cycle.  The
// software performs two byte reads with a NOP in between to honour that timing
// (see sw/common/board.h).
// -----------------------------------------------------------------------------
`default_nettype none

module soc (
    input  wire        clk,
    input  wire        reset,
    input  wire        debugReset,
    output wire        ndmreset,

    input  wire        jtag_tms,
    input  wire        jtag_tdi,
    output wire        jtag_tdo,
    input  wire        jtag_tck,

    output wire [9:0]  ext_adr,
    output wire [7:0]  ext_do,
    input  wire [7:0]  ext_di,
    output wire        ext_oe
);

    wire [11:0] mem_adr;
    wire [31:0] mem_di;
    reg  [3:0]  mem_wem;
    wire        mem_we;
    wire [31:0] mem_do;
    wire [31:0] mem_do_reg;

    wire [31:0] iBus_resp;
    reg         iBus_resp_valid;
    wire        iBus_cmd_ready;

    wire        iBus_cmd_valid;
    wire [31:0] iBus_cmd_payload_pc;

    wire [31:0] dBus_resp;
    reg         dBus_resp_valid;

    wire        dBus_cmd_valid;
    wire        dBus_cmd_payload_wr;
    wire [31:0] dBus_cmd_payload_address;
    wire [31:0] dBus_cmd_payload_data;
    wire [1:0]  dBus_cmd_payload_size;

    wire dBus_acc_ext = dBus_cmd_valid && dBus_cmd_payload_address[31];
    wire dBus_acc_ram = dBus_cmd_valid && !dBus_cmd_payload_address[31];
    wire iBus_acc_ram = iBus_cmd_valid && !dBus_acc_ram;

    reg        last_dBus_acc_ext;
    reg [9:0]  r_ext_adr;

    // The core may only fetch while it does not need the RAM for a data
    // access.  Both buses share the single-ported block RAM.
    assign iBus_cmd_ready = !dBus_acc_ram;

    assign mem_di  = dBus_cmd_payload_data;
    assign mem_we  = dBus_cmd_payload_wr && dBus_acc_ram;
    assign mem_adr = dBus_acc_ram ? dBus_cmd_payload_address[13:2]
                                  : iBus_cmd_payload_pc[13:2];

    // Byte lane mask for byte, half-word and word stores.
    always @(*) begin
        case (dBus_cmd_payload_size)
            2'b00:   mem_wem = 4'b0001 << dBus_cmd_payload_address[1:0];
            2'b01:   mem_wem = 4'b0011 << dBus_cmd_payload_address[1:0];
            default: mem_wem = 4'b1111;
        endcase
    end

    // External bus.  Addresses are held in r_ext_adr so that a peripheral can
    // keep driving its data byte after the access cycle has ended.
    assign ext_do  = dBus_cmd_payload_data[7:0];
    assign ext_oe  = dBus_acc_ext && dBus_cmd_payload_wr;
    assign ext_adr = dBus_acc_ext ? dBus_cmd_payload_address[9:0] : r_ext_adr;

    assign dBus_resp = last_dBus_acc_ext ? {ext_di, ext_di, ext_di, ext_di}
                                        : mem_do_reg;
    assign iBus_resp = mem_do_reg;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            iBus_resp_valid   <= 1'b0;
            dBus_resp_valid   <= 1'b0;
            last_dBus_acc_ext <= 1'b0;
            r_ext_adr         <= 10'd0;
        end else begin
            r_ext_adr <= ext_adr;

            dBus_resp_valid   <= (dBus_acc_ext || dBus_acc_ram) && !dBus_cmd_payload_wr;
            iBus_resp_valid   <= iBus_acc_ram;
            last_dBus_acc_ext <= dBus_acc_ext;

            if (dBus_acc_ext) begin
                r_ext_adr <= dBus_cmd_payload_address[9:0];
            end
        end
    end

    VexRiscv cpu (
        .clk                        (clk),
        .reset                      (reset),
        .debugReset                 (debugReset),
        .ndmreset                   (ndmreset),

        .jtag_tms                   (jtag_tms),
        .jtag_tdi                   (jtag_tdi),
        .jtag_tdo                   (jtag_tdo),
        .jtag_tck                   (jtag_tck),

        .iBus_cmd_valid             (iBus_cmd_valid),
        .iBus_cmd_ready             (iBus_cmd_ready),
        .iBus_cmd_payload_pc        (iBus_cmd_payload_pc),
        .iBus_rsp_valid             (iBus_resp_valid),
        .iBus_rsp_payload_error     (1'b0),
        .iBus_rsp_payload_inst      (iBus_resp),

        .dBus_cmd_valid             (dBus_cmd_valid),
        .dBus_cmd_ready             (1'b1),
        .dBus_cmd_payload_wr        (dBus_cmd_payload_wr),
        .dBus_cmd_payload_address   (dBus_cmd_payload_address),
        .dBus_cmd_payload_data      (dBus_cmd_payload_data),
        .dBus_cmd_payload_size      (dBus_cmd_payload_size),
        .dBus_rsp_ready             (dBus_resp_valid),
        .dBus_rsp_error             (1'b0),
        .dBus_rsp_data              (dBus_resp),

        .timerInterrupt             (1'b0),
        .externalInterrupt          (1'b0),
        .softwareInterrupt          (1'b0),
        .stoptime                   ()
    );

    bram #(
        .WORDS     (4096),
        .ADDR_W    (12),
        .INIT_FILE ("firmware.hex")
    ) mem (
        .clk   (clk),
        .addr  (mem_adr),
        .wdata (mem_di),
        .wem   (mem_wem),
        .we    (mem_we),
        .rdata (mem_do_reg)
    );

endmodule

`default_nettype wire
