`timescale 1ns / 1ps

module moving_average_filter(
    input  wire       clk,
    input  wire       rst,
    input  wire        enable,
    input  wire [7:0] sensor_value,
    output reg  [7:0] filtered_value
);

    reg [7:0] sample1, sample2, sample3, sample4;
    wire [9:0] sum_comb;

    // Combinational sum of the 4 samples that WILL be true after this cycle
    assign sum_comb = sensor_value + sample1 + sample2 + sample3;

    always @(posedge clk) begin
        if (rst) begin
            sample1 <= 8'd0;
            sample2 <= 8'd0;
            sample3 <= 8'd0;
            sample4 <= 8'd0;
            filtered_value <= 8'd0;
        end
        else if (enable) begin
            sample1 <= sensor_value;
            sample2 <= sample1;
            sample3 <= sample2;
            sample4 <= sample3;
            filtered_value <= sum_comb[9:2]; // divide by 4
        end
    end

endmodule