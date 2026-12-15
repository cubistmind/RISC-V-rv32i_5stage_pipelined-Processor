`timescale 1ns/1ps
module uart_tb;
localparam CLK_FREQ=1000000;
localparam BAUD=100000;
localparam CLKS_PER_BIT=CLK_FREQ/BAUD;

reg clk;
reg reset;
reg tx_start;
reg [7:0] tx_data;
wire tx;
wire [7:0] rx_data;
wire rx_valid;
wire tx_busy;
uart #(
    .CLK_FREQ(CLK_FREQ),
    .BAUD(BAUD)
) dut (
    .clk(clk),
    .reset(reset),
    .rx(tx),
    .tx_data(tx_data),
    .tx_start(tx_start),
    .tx(tx),
    .rx_data(rx_data),
    .rx_valid(rx_valid),
    .tx_busy(tx_busy)
);
initial clk=1'b0;
always #5 clk=~clk;
initial begin
    $dumpfile("uart_tb.vcd");
    $dumpvars(0,uart_tb);
    reset=1'b1;
    tx_start=1'b0;
    tx_data=8'h00;
    repeat (5) @(negedge clk);
    reset=1'b0;
    repeat (5) @(negedge clk);
    tx_data=8'hA5;
    tx_start=1'b1;
    @(negedge clk);
    tx_start=1'b0;
    fork
        begin
            wait (rx_valid==1'b1);
            if(rx_data===8'hA5) begin
                $display("PASS: RECEIVED 0x%02h correctly at time %0t",rx_data,$time);
            end else begin
                $display("FAILED:Expected 0xA% but received 0x%02h at time %0t",rx_data,$time);
            end
        end
        begin 
            repeat (20*CLKS_PER_BIT) @(negedge clk);
            $display("Timeout: rx_valid was never asserted");
            $finish;
        end
    join_any
    repeat (5) @(negedge clk);
    $finish;
end
endmodule

