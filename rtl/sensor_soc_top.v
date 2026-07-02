`timescale 1ns / 1ps

module sensor_soc_top(
    input  wire        clk,
    input  wire        rst,

    // APB3 slave interface (driven by testbench for now, later a CPU/master)
    input  wire [7:0]  PADDR,
    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [31:0] PWDATA,
    output wire [31:0] PRDATA,
    output wire        PREADY,

    // Sensor input
    input  wire [7:0]  sensor_data,

    // Outputs
    output wire         pwm_out,
    output wire         alarm,
    output wire         irq,
    output wire [7:0]   gpio_out
);

    wire       enable;
    wire [7:0] threshold;
    wire [7:0] sensor_value;
    wire [7:0] filtered_value;
    wire       irq_en;
    wire       irq_pulse;

    assign gpio_out = filtered_value;

    //------------------------------------------------
    sensor_interface SENSOR_IF (
        .clk(clk), .rst(rst), .enable(enable),
        .sensor_data(sensor_data),
        .sensor_value(sensor_value)
    );

    //------------------------------------------------
    moving_average_filter FILTER (
        .clk(clk), .rst(rst), .enable(enable),
        .sensor_value(sensor_value),
        .filtered_value(filtered_value)
    );

    //------------------------------------------------
    alarm_controller ALARM_CTRL (
        .clk(clk), .rst(rst), .enable(enable),
        .sensor_value(filtered_value),
        .threshold(threshold),
        .alarm(alarm)
    );

    //------------------------------------------------
    interrupt_controller IRQ_CTRL (
        .clk(clk), .rst(rst),
        .alarm(alarm),
        .irq_pulse(irq_pulse)
    );

    //------------------------------------------------
    pwm_controller PWM_CTRL (
        .clk(clk), .rst(rst), .enable(enable),
        .duty_cycle(filtered_value),
        .pwm_out(pwm_out)
    );

    //------------------------------------------------
    register_bank REG_BANK (
        .clk(clk), .rst(rst),
        .PADDR(PADDR), .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PWDATA(PWDATA), .PRDATA(PRDATA), .PREADY(PREADY),
        .enable(enable),
        .threshold(threshold),
        .sensor_value_raw(sensor_value),
        .filtered_value(filtered_value),
        .alarm(alarm),
        .irq_en(irq_en),
        .irq_pulse(irq_pulse),
        .irq_out(irq)
    );

endmodule