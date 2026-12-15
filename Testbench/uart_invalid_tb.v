
`timescale 1ns/1ps

module uart_invalid_tb;

    reg clk = 0;
    reg reset = 1;
    reg rx = 1;
    reg tx_start = 0;
    reg [7:0] tx_data = 0;

    wire tx;
    wire tx_busy;
    wire [7:0] rx_data;
    wire rx_valid;

    integer i;
    integer valid_count = 0;

    // 100 MHz clock
    always #5 clk = ~clk;

    uart #(
        .CLK_FREQ(100000000),
        .BAUD(100000)
    ) dut (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx(tx),
        .tx_busy(tx_busy),
        .rx(rx),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    // Count any accepted frames
    always @(posedge clk) begin
        if (rx_valid)
            valid_count = valid_count + 1;
    end

    initial begin
        $dumpfile("uart_invalid_tb.vcd");
        $dumpvars(0, uart_invalid_tb);

        // Reset receiver
        #100;
        reset = 0;
        #100;

        // TEST 1: Invalid stop bit
        $display("TEST 1: Invalid stop bit");

        rx = 0;       // Start bit
        #10000;

        // Send 0x41, LSB first
        for (i = 0; i < 8; i = i + 1) begin
            rx = (8'h41 >> i) & 1'b1;
            #10000;
        end

        rx = 0;       // INVALID stop bit
        #10000;

        // Reset receiver before testing noise
rx = 1;
reset = 1;
repeat (5) @(posedge clk);
reset = 0;
repeat (10) @(posedge clk);

// Apply a short 100 ns noise pulse
rx = 0;
#100;
rx = 1;

#20000;

        if (valid_count == 0)
            $display("PASS: Invalid frame rejected");
        else
            $display("FAIL: Invalid frame accepted");

        // TEST 2: Short noise pulse
        $display("TEST 2: Short RX noise pulse");

        rx = 0;
        #100;         // Only 100 ns, not 10 us
        rx = 1;
        #20000;

        if (valid_count == 0)
            $display("PASS: Short noise pulse rejected");
        else
            $display("FAIL: Noise caused a valid frame");

        $finish;
    end

endmodule
