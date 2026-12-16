`timescale 1ns/1ps

module rv32i_pipeline_tb;

    reg clk = 0;
    reg reset;
    reg [31:0] uart_rx;
    wire [31:0] uart_tx;

    reg [7:0] received_byte;
    integer input_byte;
    integer i;

    rv32i_pipeline dut (
        .clk(clk),
        .reset(reset),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx)
    );

    always #5 clk = ~clk;

    // Send one UART frame to the CPU
    task send_uart_byte;
        input [7:0] data;
        integer bit_index;
        begin
            uart_rx = 32'h0; // Start bit
            #10000;

            for (bit_index = 0; bit_index < 8;
                 bit_index = bit_index + 1) begin
                uart_rx = {31'b0, data[bit_index]};
                #10000;
            end

            uart_rx = 32'h1; // Stop bit
            #10000;
        end
    endtask

// Decode one UART frame sent by the CPU
    task receive_uart_byte;
        output [7:0] data;
        integer bit_index;
        begin
            data = 8'h00;

            @(negedge uart_tx[0]);

// Start bit (10 us), then first data-bit center
            #15000;

            for (bit_index = 0; bit_index < 8;
                 bit_index = bit_index + 1) begin
                data[bit_index] = uart_tx[0];
                #10000;
            end

            if (uart_tx[0] !== 1'b1)
                $display("ERROR: Invalid UART stop bit");
        end
    endtask

    initial begin
        $dumpfile("rv32i_uart_c_terminal.vcd");
        $dumpvars(0, rv32i_pipeline_tb);

        if (!$value$plusargs("BYTE=%h", input_byte))
            input_byte = 8'h41;

        uart_rx = 32'h1;
        reset = 1;

        repeat (5) @(negedge clk);
        reset = 0;

        #1000;

        fork
            begin
                send_uart_byte(input_byte[7:0]);
            end

            begin
                receive_uart_byte(received_byte);
            end
        join

        #100;

        $display("CPU_RX_HEX=%02h", input_byte[7:0]);
        $display("CPU_TX_HEX=%02h", received_byte);
        $display("CPU_X3_HEX=%08h",
                 dut.u_regfile.registers[3]);

        if (received_byte == input_byte[7:0] &&
            dut.u_regfile.registers[3] ==
                {24'h0, input_byte[7:0]})
            $display("STEP 33 PASSED!");
        else
            $display("STEP 33 FAILED!");

        $finish;
    end

    // Prevent simulation from hanging indefinitely
    initial begin
        #300000;
        $display("STEP 33 FAILED: TIMEOUT");
        $finish;
    end

endmodule
