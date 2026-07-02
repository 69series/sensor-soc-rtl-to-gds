`timescale 1ns / 1ps


module sensor_interface(

    input wire clk,
    input wire rst,

    input wire enable,

    input wire [7:0] sensor_data,

    output reg [7:0] sensor_value

);


always @(posedge clk)
begin

    if(rst)
    begin
        sensor_value <= 8'b00000000;
    end

    else if(enable)
    begin
        sensor_value <= sensor_data;
    end

end


endmodule