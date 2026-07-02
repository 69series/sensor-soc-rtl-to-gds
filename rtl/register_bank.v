`timescale 1ns / 1ps

module register_bank(
    input  wire        clk,
    input  wire        rst,

    // APB3 slave interface
    input  wire [7:0]  PADDR,
    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [31:0] PWDATA,
    output reg  [31:0] PRDATA,
    output wire        PREADY,

    // Hardware-facing signals
    output reg          enable,
    output reg  [7:0]   threshold,
    input  wire [7:0]   sensor_value_raw,
    input  wire [7:0]   filtered_value,
    input  wire         alarm,
    output reg           irq_en,
    input  wire          irq_pulse,   // pulse from alarm/interrupt logic
    output wire           irq_out
);

    localparam ADDR_CTRL         = 8'h00;
    localparam ADDR_THRESHOLD    = 8'h04;
    localparam ADDR_STATUS       = 8'h08;
    localparam ADDR_FILTERED_VAL = 8'h0C;
    localparam ADDR_IRQ_EN       = 8'h10;
    localparam ADDR_IRQ_STATUS   = 8'h14;

    reg irq_status;

    assign PREADY = 1'b1; // no wait states needed for this simple slave
    assign irq_out = irq_en & irq_status;

    wire apb_write = PSEL & PENABLE & PWRITE;
    wire apb_read  = PSEL & PENABLE & ~PWRITE;

    // Write path
    always @(posedge clk) begin
        if (rst) begin
            enable     <= 1'b0;
            threshold  <= 8'd100;
            irq_en     <= 1'b0;
            irq_status <= 1'b0;
        end
        else begin
            if (irq_pulse)
                irq_status <= 1'b1; // hardware sets on event

            if (apb_write) begin
                case (PADDR)
                    ADDR_CTRL:       enable    <= PWDATA[0];
                    ADDR_THRESHOLD:  threshold <= PWDATA[7:0];
                    ADDR_IRQ_EN:     irq_en    <= PWDATA[0];
                    ADDR_IRQ_STATUS: if (PWDATA[0]) irq_status <= 1'b0; // write-1-to-clear
                    default: ;
                endcase
            end
        end
    end

    // Read path
    always @(*) begin
        PRDATA = 32'd0;
        if (apb_read) begin
            case (PADDR)
                ADDR_CTRL:         PRDATA = {31'd0, enable};
                ADDR_THRESHOLD:    PRDATA = {24'd0, threshold};
                ADDR_STATUS:       PRDATA = {23'd0, sensor_value_raw, alarm};
                ADDR_FILTERED_VAL: PRDATA = {24'd0, filtered_value};
                ADDR_IRQ_EN:       PRDATA = {31'd0, irq_en};
                ADDR_IRQ_STATUS:   PRDATA = {31'd0, irq_status};
                default: PRDATA = 32'd0;
            endcase
        end
    end

endmodule