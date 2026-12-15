module uart_mmio #(
    parameter integer CLK_FREQ=100000000,
    parameter integer BAUD=100000
)(
    input wire clk,
    input wire reset,
    input wire [31:0] addr,
    input wire [31:0] write_data,
    input wire write_enable,
    input wire read_enable,
    output reg [31:0] read_data,
    input wire rx,
    output wire tx  
);

    

localparam UART_DATA    = 32'h10000000;
localparam UART_STATUS  = 32'h10000004;
localparam UART_CONTROL = 32'h10000008;
reg [7:0] uart_tx_data;
reg uart_tx_start;
reg uart_enable;

wire [7:0] uart_rx_data;
wire uart_rx_valid; 
wire uart_tx_busy;
reg [7:0] rx_data_reg;
reg rx_valid_reg;

uart #(
    .CLK_FREQ(CLK_FREQ),
    .BAUD(BAUD)
) u_uart (
    .clk(clk),
    .reset(reset),

    .rx(rx),
    .tx(tx),

    .tx_start(uart_tx_start),
    .tx_data(uart_tx_data),

    .rx_data(uart_rx_data),
    .rx_valid(uart_rx_valid),

    .tx_busy(uart_tx_busy)
);


always @(posedge clk) begin

    if (reset) begin
        uart_tx_data  <= 8'h00;
        uart_tx_start  <= 1'b0;
        uart_enable    <= 1'b0;
        rx_data_reg<=8'h00;
        rx_valid_reg<=1'b0;

    end

    else begin

        uart_tx_start <= 1'b0;

        if (write_enable) begin

            case (addr)

                UART_DATA: begin

                    if (uart_enable && !uart_tx_busy) begin
                        uart_tx_data <= write_data[7:0];
                        uart_tx_start <= 1'b1;
                    end

                end

                UART_CONTROL: begin
                    uart_enable <= write_data[0];
                end

            endcase

        end
        // Store received UART byte
if (uart_rx_valid) begin

    rx_data_reg <= uart_rx_data;
    rx_valid_reg <= 1'b1;

end

// Clear RX valid when software reads UART_DATA
if (read_enable && addr == UART_DATA) begin

    rx_valid_reg <= 1'b0;

end

    end

end
always @(*) begin

    read_data = 32'h00000000;

    if (read_enable) begin

        case (addr)

            UART_DATA: begin
                read_data = {24'h000000, rx_data_reg};
            end

            UART_STATUS: begin
        read_data = {
        30'h00000000,
        uart_tx_busy,
        rx_valid_reg
    };
end

            UART_CONTROL: begin
                read_data = {31'h00000000, uart_enable};
            end

            default: begin
                read_data = 32'h00000000;
            end

        endcase

    end

end
endmodule
