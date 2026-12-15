module uart #(
    parameter integer CLK_FREQ =50000000,
    parameter integer BAUD=115200
)(
    input wire clk,
    input wire reset,
    input wire rx,
    input wire tx_start,
    output reg tx,
    output reg [7:0] rx_data,
    output reg  rx_valid,
    input wire [7:0] tx_data,
    output wire tx_busy
);
localparam integer CLKS_PER_BIT=CLK_FREQ/BAUD;
localparam integer HALF_BIT=CLKS_PER_BIT/2;
localparam [1:0] TX_IDLE=2'b0,
                 TX_START=2'd1,
                 TX_DATA=2'd2,
                 TX_STOP=2'd3;
reg [1:0] tx_state;
reg [31:0] tx_count;
reg [2:0] tx_bit;
reg [7:0] tx_shift;
assign tx_busy=(tx_state!=TX_IDLE);
always @(posedge clk) begin
    if(reset) begin
        tx_state<=TX_IDLE;
        tx<=1'b1;
        tx_count<=0;
        tx_bit<=0;
        tx_shift<=0;
    end 
    else begin
case(tx_state)
(TX_IDLE): begin
    tx<=1'b1;
    tx_count<=0;
        if(tx_start) begin
            tx_shift<=tx_data;
            tx_state<=TX_START;
            tx<=1'b0;
        end
end
TX_START: begin
                    if (tx_count == CLKS_PER_BIT - 1) begin
                        tx_count <= 0;
                        tx_bit <= 0;
                        tx <= tx_shift[0];
                        tx_state <= TX_DATA;
                    end else begin
                        tx_count <= tx_count + 1'b1;
                    end
                end

TX_DATA: begin
                    if (tx_count == CLKS_PER_BIT - 1) begin
                        tx_count <= 0;

                        if (tx_bit == 3'd7) begin
                            tx <= 1'b1;
                            tx_state <= TX_STOP;
                        end else begin
                            tx_bit <= tx_bit + 1'b1;
                            tx <= tx_shift[tx_bit + 1'b1];
                        end
                    end else begin
                        tx_count <= tx_count + 1'b1;
                    end
                end

TX_STOP: begin
                    if (tx_count == CLKS_PER_BIT - 1) begin
                        tx_count <= 0;
                        tx_state <= TX_IDLE;
                        tx <= 1'b1;
                    end else begin
                        tx_count <= tx_count + 1'b1;
                    end
                end

 default: begin
                    tx_state <= TX_IDLE;
                    tx <= 1'b1;
                    tx_count <= 0;
                end
            endcase
        end
    end
localparam [1:0] RX_IDLE=2'b0,
                 RX_START=2'd1,
                 RX_DATA=2'd2,
                 RX_STOP=2'd3;
reg [1:0] rx_state;
reg [31:0] rx_count;
reg [2:0] rx_bit;
reg [7:0] rx_shift;

reg rx_sync1,rx_sync2;

always @(posedge clk) begin
    if(reset) begin
        rx_sync1<=1'b1;
        rx_sync2<=1'b1;
    
    end 
    else begin
        rx_sync1<=rx;
        rx_sync2<=rx_sync1;
    end
end

always @(posedge clk) begin

if (reset) begin
    rx_state<=RX_IDLE;
    rx_count<=0;
    rx_bit<=0;
    rx_data<=8'd0;
    rx_valid<=0;
    rx_shift<=0;
end
else begin
    rx_valid<=1'b0;
case (rx_state) 
    RX_IDLE: begin
        rx_count<=0;
        if(!rx_sync2) begin
            rx_state<=RX_START;
        end
    end
        RX_START: begin
            if(rx_count==HALF_BIT-1) begin
                rx_count<=0;
                if(!rx_sync2) begin
                    rx_bit<=0;
                    rx_state<=RX_DATA;
                end
                else begin 
                    rx_state<=RX_IDLE;
                end
            end else begin
                rx_count<=rx_count+1'b1;
            end
        end
        RX_DATA: begin
                    if (rx_count == CLKS_PER_BIT - 1) begin
                        rx_count <= 0;
                        rx_shift[rx_bit] <= rx_sync2;

                        if (rx_bit == 3'd7)
                            rx_state <= RX_STOP;
                        else
                            rx_bit <= rx_bit + 1'b1;
                    end else begin
                        rx_count <= rx_count + 1'b1;
                    end
                end
        RX_STOP: begin
            if(rx_count==HALF_BIT-1) begin
                rx_count<=0;
                rx_state<=RX_IDLE;
              if(rx_sync2) begin
                rx_valid<=1'b1;
                rx_data<=rx_shift;
              end 
            end
            else begin
                rx_count<=rx_count+1'b1;
            end
        end
        default: begin
            rx_state<=RX_IDLE;
            rx_count<=0;
        end

endcase
end
end
endmodule