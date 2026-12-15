
`timescale 1ns/1ps

module cpu_terminal_tb;

    reg clk = 0;
    reg reset;

    reg [31:0] uart_rx;
    wire [31:0] uart_tx;

    integer input_file;
    integer output_file;

    integer scan_result;
    integer sequence_number;
    integer last_sequence = 0;
    integer input_byte;

    reg [7:0] received_byte;

    rv32i_pipeline dut (
        .clk(clk),
        .reset(reset),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx)
    );

    always #5 clk = ~clk;

    // Send one byte through UART RX
    task send_uart_byte;
        input [7:0] data;
        integer bit_index;
        begin
            uart_rx = 0;
            #10000;

            for (bit_index = 0; bit_index < 8;
                 bit_index = bit_index + 1) begin
                uart_rx = data[bit_index];
                #10000;
            end

            uart_rx = 1;
            #10000;
        end
    endtask

    // Receive one byte from UART TX
    task receive_uart_byte;
        output [7:0] data;
        integer bit_index;
        begin
            data = 0;

            @(negedge uart_tx[0]);

            // Wait until the center of the first data bit
            #15000;

            for (bit_index = 0; bit_index < 8;
                 bit_index = bit_index + 1) begin
                data[bit_index] = uart_tx[0];
                #10000;
            end
        end
    endtask

    // Initialize CPU
    initial begin
        uart_rx = 1;
        reset = 1;

        $dumpfile("cpu_terminal.vcd");
        $dumpvars(0, cpu_terminal_tb);

        repeat (5) @(negedge clk);
        reset = 0;

        $display("RV32I CPU TERMINAL STARTED");
    end

    // Continuously check for C input
    initial begin
        forever begin
            #1000;

            input_file = $fopen("cpu_input.txt", "r");

            if (input_file != 0) begin

                scan_result = $fscanf(
                    input_file,
                    "%d %h",
                    sequence_number,
                    input_byte
                );

                $fclose(input_file);

                if (scan_result == 2 &&
                    sequence_number > last_sequence) begin

                    last_sequence = sequence_number;

                    $display("CPU RECEIVED: %c",
                             input_byte);

                    fork
                        send_uart_byte(input_byte[7:0]);
                        receive_uart_byte(received_byte);
                    join

                    output_file = $fopen(
                        "cpu_output.txt", "w"
                    );

                    if (output_file != 0) begin
                        $fdisplay(
                            output_file,
                            "%d %02h",
                            sequence_number,
                            received_byte
                        );

                        $fclose(output_file);

                        $display("CPU TRANSMITTED: %c",
                                 received_byte);
                    end
                end
            end
        end
    end

endmodule
