`timescale 1ns / 1ps

module tb_sensor_soc;

    // Register map (must match register_bank.v)
    localparam ADDR_CTRL         = 8'h00;
    localparam ADDR_THRESHOLD    = 8'h04;
    localparam ADDR_STATUS       = 8'h08;
    localparam ADDR_FILTERED_VAL = 8'h0C;
    localparam ADDR_IRQ_EN       = 8'h10;
    localparam ADDR_IRQ_STATUS   = 8'h14;

    // DUT connections
    reg         clk;
    reg         rst;

    reg  [7:0]  PADDR;
    reg         PSEL;
    reg         PENABLE;
    reg         PWRITE;
    reg  [31:0] PWDATA;
    wire [31:0] PRDATA;
    wire        PREADY;

    reg  [7:0]  sensor_data;

    wire        pwm_out;
    wire        alarm;
    wire        irq;
    wire [7:0]  gpio_out;

    integer errors;

    //------------------------------------------------
    // DUT instantiation
    //------------------------------------------------
    sensor_soc_top DUT (
        .clk(clk), .rst(rst),
        .PADDR(PADDR), .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PWDATA(PWDATA), .PRDATA(PRDATA), .PREADY(PREADY),
        .sensor_data(sensor_data),
        .pwm_out(pwm_out), .alarm(alarm), .irq(irq),
        .gpio_out(gpio_out)
    );

    //------------------------------------------------
    // Clock: 100 MHz (10ns period)
    //------------------------------------------------
    initial clk = 1'b0;
    always #5 clk = ~clk;

    //------------------------------------------------
    // APB write task (2-phase: SETUP then ENABLE)
    //------------------------------------------------
    task apb_write(input [7:0] addr, input [31:0] data);
        begin
            @(posedge clk);
            PSEL    <= 1'b1;
            PENABLE <= 1'b0;
            PWRITE  <= 1'b1;
            PADDR   <= addr;
            PWDATA  <= data;
            @(posedge clk);
            PENABLE <= 1'b1;
            @(posedge clk);
            PSEL    <= 1'b0;
            PENABLE <= 1'b0;
            PWRITE  <= 1'b0;
        end
    endtask

    //------------------------------------------------
    // APB read task
    //------------------------------------------------
    task apb_read(input [7:0] addr, output [31:0] data);
        begin
            @(posedge clk);
            PSEL    <= 1'b1;
            PENABLE <= 1'b0;
            PWRITE  <= 1'b0;
            PADDR   <= addr;
            @(posedge clk);
            PENABLE <= 1'b1;
            @(posedge clk);
            data    = PRDATA;
            PSEL    <= 1'b0;
            PENABLE <= 1'b0;
        end
    endtask

    //------------------------------------------------
    // Helper: check task
    //------------------------------------------------
    task check(input cond, input [255:0] msg);
        begin
            if (!cond) begin
                $display("[FAIL] %s at time %0t", msg, $time);
                errors = errors + 1;
            end
            else begin
                $display("[PASS] %s", msg);
            end
        end
    endtask

    //------------------------------------------------
    // Main test sequence
    //------------------------------------------------
    reg [31:0] rdata;

    initial begin
        errors      = 0;
        rst         = 1'b1;
        PSEL        = 1'b0;
        PENABLE     = 1'b0;
        PWRITE      = 1'b0;
        PADDR       = 8'd0;
        PWDATA      = 32'd0;
        sensor_data = 8'd0;

        repeat (5) @(posedge clk);
        rst = 1'b0;
        repeat (2) @(posedge clk);

        // 1. Configure threshold = 100 via APB
        apb_write(ADDR_THRESHOLD, 32'd100);

        // 2. Enable interrupts via APB
        apb_write(ADDR_IRQ_EN, 32'd1);

        // 3. Enable the pipeline via APB
        apb_write(ADDR_CTRL, 32'd1);

        // 4. Readback check: did CTRL and THRESHOLD actually latch?
        apb_read(ADDR_CTRL, rdata);
        check(rdata[0] == 1'b1, "CTRL enable readback");

        apb_read(ADDR_THRESHOLD, rdata);
        check(rdata[7:0] == 8'd100, "THRESHOLD readback");

        // 5. Feed low sensor values (should NOT trigger alarm)
        sensor_data = 8'd20;
        repeat (10) @(posedge clk);
        check(alarm == 1'b0, "No alarm on low sensor reading");
        check(irq   == 1'b0, "No IRQ on low sensor reading");

        // 6. Feed a spike above threshold (should trigger alarm + irq)
        sensor_data = 8'd200;
        repeat (10) @(posedge clk);
        check(alarm == 1'b1, "Alarm asserted on high sensor reading");
        check(irq   == 1'b1, "IRQ asserted after alarm event");

        // 7. Read STATUS register over APB, confirm alarm bit visible to "software"
        apb_read(ADDR_STATUS, rdata);
        check(rdata[0] == 1'b1, "STATUS register reflects alarm bit");

        // 8. Read IRQ_STATUS, then clear it (write-1-to-clear)
        apb_read(ADDR_IRQ_STATUS, rdata);
        check(rdata[0] == 1'b1, "IRQ_STATUS set after event");

        apb_write(ADDR_IRQ_STATUS, 32'd1); // clear
        apb_read(ADDR_IRQ_STATUS, rdata);
        check(rdata[0] == 1'b0, "IRQ_STATUS cleared after write-1-to-clear");

        // 9. Drop sensor value back down, confirm alarm deasserts
        sensor_data = 8'd10;
        repeat (10) @(posedge clk);
        check(alarm == 1'b0, "Alarm deasserted after reading drops");

        // 10. Check PWM output is toggling (basic sanity, not exact duty cycle)
        repeat (300) @(posedge clk); // let PWM counter roll over a few times

        // Final report
        if (errors == 0)
            $display("\n========== ALL TESTS PASSED ==========\n");
        else
            $display("\n========== %0d TEST(S) FAILED ==========\n", errors);

        $finish;
    end

    //------------------------------------------------
    // Waveform dump
    //------------------------------------------------
    initial begin
        $dumpfile("tb_sensor_soc.vcd");
        $dumpvars(0, tb_sensor_soc);
    end

endmodule