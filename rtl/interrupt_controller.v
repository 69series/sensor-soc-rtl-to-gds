`timescale 1ns / 1ps

module interrupt_controller(
    input  wire clk,
    input  wire rst,
    input  wire alarm,
    output reg  irq_pulse
);

    reg alarm_d;

    always @(posedge clk) begin
        if (rst) begin
            alarm_d   <= 1'b0;
            irq_pulse <= 1'b0;
        end
        else begin
            alarm_d   <= alarm;
            irq_pulse <= alarm & ~alarm_d; // rising-edge detect
        end
    end

endmodule