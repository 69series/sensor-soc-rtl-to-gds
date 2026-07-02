`timescale 1ns / 1ps


module alarm_controller(

    input wire clk,
    input wire rst,

    input wire [7:0] sensor_value,

    input wire [7:0] threshold,

    input wire enable,


    output reg alarm

);


always @(posedge clk)
begin

    if(rst)
    begin
        alarm <= 1'b0;
    end


    else if(enable)
    begin

        if(sensor_value >= threshold)
        begin
            alarm <= 1'b1;
        end

        else
        begin
            alarm <= 1'b0;
        end

    end


    else
    begin
        alarm <= 1'b0;
    end


end


endmodule