`timescale 1ns/1ps

module uart_rx_tb;
localparam CLK_FREQ=100000000;
localparam BAUD=100000;
localparam CLKS_PER_BIT=CLK_FREQ/BAUD;
reg clk;
reg reset;
reg rx;
reg tx;
reg test_done;
wire [7:0] rx_data;
wire rx_valid;
wire tx_busy;
uart #(
    .CLK_FREQ(CLK_FREQ),
    .BAUD(BAUD)
)dut (
    .clk(clk),
    .reset(reset),
    .rx(rx),
    .tx_start(1'b0),
    .tx_data(8'h00),
    .tx(tx),
    .rx_data(rx_data),
    .rx_valid(rx_valid),
    .tx_busy(tx_busy)
);
initial clk=1'b0;
always #5 clk=~clk;
task send_bit;
    input bit_value;
    begin
        rx=bit_value;
        repeat (CLKS_PER_BIT) @(negedge clk);

    end 
endtask

task send_byte;
    input [7:0] data;
    integer i;
    begin 
        send_bit(1'b0);//satrt bit

        for(i=0;i<8;i=i+1)
            send_bit(data[i]);
        send_bit(1'b1);//stop bit
    end
endtask

initial begin
    $dumpfile("uart_rx-tb.vcd");
    $dumpvars(0,uart_rx_tb);
    reset=1'b1;
    rx=1'b1;
    repeat (5) @(negedge clk);
    reset=1'b0;
    repeat (5) @(negedge clk);
    test_done=1'b0;
   

fork

    // Branch 1: Send UART byte
    begin
        send_byte(8'hA5);
    end

    // Branch 2: Monitor receiver
    begin
        wait(rx_valid == 1'b1);

        if(rx_data == 8'hA5)
            $display("RX PASSED: received data = %02h", rx_data);
        else
            $display("RX FAILED: received data = %02h", rx_data);

        test_done = 1'b1;
    end

    // Branch 3: Timeout
    begin
        repeat (20 * CLKS_PER_BIT)
            @(negedge clk);

        if(test_done == 1'b0) begin
            $display("RX FAILED: TIMEOUT - rx_valid was never asserted");
            test_done = 1'b1;
        end
    end

join_any

disable fork;


repeat (5) @(negedge clk);
$finish;
end

endmodule