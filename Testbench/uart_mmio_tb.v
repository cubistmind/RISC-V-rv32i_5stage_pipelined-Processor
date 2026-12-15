`timescale 1ns/1ps

module uart_mmio_tb;

    // =====================================================
    // 1. CLOCK AND RESET
    // =====================================================

    reg clk;
    reg reset;

    initial begin
        clk = 1'b0;
    end

    always #5 clk = ~clk;


    // =====================================================
    // 2. MMIO SIGNALS
    // =====================================================

    reg  [31:0] addr;
    reg         write_enable;
    reg         read_enable;
    reg  [31:0] write_data;

    wire [31:0] read_data;


    // =====================================================
    // 3. UART SIGNALS
    // =====================================================

    wire uart_tx;
    wire uart_rx;

    // Loop TX back to RX for testing.
    assign uart_rx = uart_tx;


    // =====================================================
    // 4. UART MMIO ADDRESS MAP
    // =====================================================

    localparam UART_BASE    = 32'h10000000;

    localparam UART_DATA    = UART_BASE + 32'h00;
    localparam UART_STATUS  = UART_BASE + 32'h04;
    localparam UART_CONTROL = UART_BASE + 32'h08;


    // =====================================================
    // 5. DUT
    // =====================================================

       uart_mmio #(
        .CLK_FREQ(100000000),
        .BAUD(100000)
    ) dut (

        .clk         (clk),
        .reset       (reset),

        .addr        (addr),
        .write_data  (write_data),
        .write_enable(write_enable),
        .read_enable (read_enable),
        .read_data   (read_data),

        .rx          (uart_rx),
        .tx          (uart_tx)

    );

    // =====================================================
    // 6. MMIO WRITE TASK
    // =====================================================

    task mmio_write;

        input [31:0] address;
        input [31:0] data;

        begin

            @(negedge clk);

            addr         = address;
            write_data   = data;
            write_enable = 1'b1;
            read_enable  = 1'b0;

            @(negedge clk);

            write_enable = 1'b0;
            addr         = 32'b0;
            write_data   = 32'b0;

            repeat (2) @(negedge clk);

        end

    endtask


    // =====================================================
    // 7. MMIO READ TASK
    // =====================================================

    task mmio_read;

        input  [31:0] address;
        output [31:0] data;

        begin

            @(negedge clk);

            addr         = address;
            read_enable  = 1'b1;
            write_enable = 1'b0;

            // Allow combinational read logic to settle.
            #1;

            // Capture the read result BEFORE removing address.
            data = read_data;

            @(negedge clk);

            read_enable = 1'b0;
            addr        = 32'b0;

            @(negedge clk);

        end

    endtask


    // =====================================================
    // 8. TEST VARIABLES
    // =====================================================

    reg [31:0] status_data;
    reg [31:0] received_data;

    integer timeout_count;

    reg test_pass;


    // =====================================================
    // 9. MAIN TEST
    // =====================================================

    initial begin

        $dumpfile("uart_mmio_tb.vcd");
        $dumpvars(0, uart_mmio_tb);


        // -------------------------------------------------
        // Initialize
        // -------------------------------------------------

        reset        = 1'b1;

        addr         = 32'b0;
        write_enable = 1'b0;
        read_enable  = 1'b0;
        write_data   = 32'b0;

        status_data   = 32'b0;
        received_data = 32'b0;

        timeout_count = 0;
        test_pass     = 1'b1;


        // -------------------------------------------------
        // Reset
        // -------------------------------------------------

        repeat (5) @(negedge clk);

        reset = 1'b0;

        repeat (5) @(negedge clk);


        $display("--------------------------------------");
        $display(" UART MMIO TEST STARTED");
        $display("--------------------------------------");


        // =================================================
        // TEST 1: ENABLE UART
        // =================================================

        $display("");
        $display("TEST 1: UART ENABLE");

        mmio_write(UART_CONTROL, 32'h00000001);

        $display("UART enable write completed");


        // =================================================
        // TEST 2: TRANSMIT BYTE
        // =================================================

        $display("");
        $display("TEST 2: UART TRANSMISSION");

        // Transmit ASCII character A.
        // ASCII A = 0x41.

        mmio_write(UART_DATA, 32'h00000041);

        $display("UART TX write completed: 0x41");


        // =================================================
        // TEST 3: WAIT FOR RX VALID
        // =================================================

        $display("");
        $display("TEST 3: WAIT FOR LOOPBACK RX");


        timeout_count = 0;

        status_data = 32'b0;

        while ((status_data[0] == 1'b0) &&
               (timeout_count < 200000)) begin

            mmio_read(UART_STATUS, status_data);

            timeout_count = timeout_count + 1;

        end


        // -------------------------------------------------
        // Check RX status
        // -------------------------------------------------

        if (status_data[0] == 1'b1) begin

            $display("RX VALID detected");

        end
        else begin

            $display("ERROR: RX VALID timeout");

            test_pass = 1'b0;

        end


        // =================================================
        // TEST 4: READ RECEIVED DATA
        // =================================================

        $display("");
        $display("TEST 4: READ UART DATA");


        mmio_read(UART_DATA, received_data);


        $display("Received data = 0x%02h",
                 received_data[7:0]);


        // -------------------------------------------------
        // Check received byte
        // -------------------------------------------------

        if (received_data[7:0] == 8'h41) begin

            $display("RX DATA PASSED");

        end
        else begin

            $display("RX DATA FAILED");

            $display("Expected = 0x41");
            $display("Actual   = 0x%02h",
                     received_data[7:0]);

            test_pass = 1'b0;

        end


        // =================================================
        // TEST 5: FINAL RESULT
        // =================================================

        $display("");
        $display("--------------------------------------");

        if (test_pass == 1'b1) begin

            $display("UART MMIO TEST PASSED");

        end
        else begin

            $display("UART MMIO TEST FAILED");

        end

        $display("--------------------------------------");


        repeat (5) @(negedge clk);

        $finish;

    end

endmodule