`timescale 1ns / 1ps

module pwm_controller(
    input  wire       clk,
    input  wire       rst,
    input  wire       enable,
    input  wire [7:0] duty_cycle,
    output reg        pwm_out
);

    reg [7:0] counter;

    always @(posedge clk) begin
        if (rst) begin
            counter <= 8'd0;
            pwm_out <= 1'b0;
        end
        else if (enable) begin
            counter <= counter + 1'b1;
            pwm_out <= (counter < duty_cycle);
        end
        else begin
            pwm_out <= 1'b0;
        end
    end

endmodule