
`timescale 1ns/1ps

module uart_mmio_decode_tb;

    reg clk;
    reg reset;
    reg [31:0] addr;
    reg [31:0] write_data;
    reg write_enable;
    reg read_enable;
    reg rx;

    wire [31:0] read_data;
    wire tx;

    uart_mmio uut (
        .clk(clk),
        .reset(reset),
        .addr(addr),
        .write_data(write_data),
        .write_enable(write_enable),
        .read_enable(read_enable),
        .read_data(read_data),
        .rx(rx),
        .tx(tx)
    );

    always #5 clk = ~clk;

    initial begin

        $dumpfile("uart_mmio_decode_tb.vcd");
        $dumpvars(0, uart_mmio_decode_tb);

        clk = 0;
        reset = 1;
        addr = 0;
        write_data = 0;
        write_enable = 0;
        read_enable = 0;
        rx = 1;

        repeat (5) @(posedge clk);
        reset = 0;

        // Enable UART through CONTROL
        @(negedge clk);
        addr = 32'h10000008;
        write_data = 32'h00000001;
        write_enable = 1;

        @(negedge clk);
        write_enable = 0;
// Read STATUS while UART is idle
@(negedge clk);
addr = 32'h10000004;
read_enable = 1;
#1;
$display("STATUS while idle = %h", read_data);
        // Read CONTROL
        read_enable = 1;
        #1;
        $display("CONTROL read = %h", read_data);
        // Test CONTROL disable
@(negedge clk);
addr = 32'h10000008;
write_data = 32'h00000000;
write_enable = 1;

@(negedge clk);
write_enable = 0;
read_enable = 1;

#1;
$display("CONTROL after disable = %h", read_data);

// Test CONTROL enable again
@(negedge clk);
write_data = 32'h00000001;
write_enable = 1;

@(negedge clk);
write_enable = 0;
read_enable = 1;

#1;
$display("CONTROL after enable = %h", read_data);

        // Read STATUS
        addr = 32'h10000004;
        #1;
        $display("STATUS read = %h", read_data);

        // Read DATA
        addr = 32'h10000000;
        #1;
        $display("DATA read = %h", read_data);

        // Read invalid address
        addr = 32'h1000000C;
        #1;
        $display("INVALID read = %h", read_data);

        // Write to invalid address
        @(negedge clk);
        addr = 32'h1000000C;
        write_data = 32'hFFFFFFFF;
        write_enable = 1;

        @(negedge clk);
        write_enable = 0;
        read_enable = 1;
        addr = 32'h10000008;
        #1;
        $display("CONTROL after invalid write = %h", read_data);
// Send byte 0x41 into UART RX
@(negedge clk);
rx = 0;

// Start bit: 10 us
#10000;

// Data bits: 0x41, LSB first
rx = 1;  #10000;  // bit 0
rx = 0;  #10000;  // bit 1
rx = 0;  #10000;  // bit 2
rx = 0;  #10000;  // bit 3
rx = 0;  #10000;  // bit 4
rx = 0;  #10000;  // bit 5
rx = 1;  #10000;  // bit 6
rx = 0;  #10000;  // bit 7

// Stop bit
rx = 1;
#12000;

// Read DATA register
addr = 32'h10000000;
read_enable = 1;
#1;
$display("DATA read after RX = %h", read_data);
// Write 0x41 to UART DATA register
@(negedge clk);
addr = 32'h10000000;
write_data = 32'h00000041;
write_enable = 1;

@(negedge clk);
write_enable = 0;

// Wait for UART transmission to complete
#110000;

$display("TX output after DATA write = %b", tx);
        $finish;
    end

endmodule
