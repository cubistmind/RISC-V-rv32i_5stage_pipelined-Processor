module dmem(
    input         clk,
    input         MemWrite,
    input         MemRead,
    input  [1:0]  MemSize,       // 00=byte, 01=halfword, 10=word
    input         LoadUnsigned,  // 1 for LBU/LHU
    input  [31:0] addr,
    input  [31:0] write_data,
    output reg [31:0] read_data
);

    reg [31:0] RAM [0:63];

    integer i;
    reg [31:0] word;
    reg [7:0] selected_byte;
    reg [15:0] selected_half;

    initial begin
        for (i = 0; i < 64; i = i + 1)
            RAM[i] = 32'b0;

        RAM[0] = 32'd12;
    end

    // Store operations
    always @(posedge clk) begin
    if (MemWrite && (addr[31:2] < 64)) begin
        case (MemSize)
            2'b00: begin // SB
                case (addr[1:0])
                    2'b00: RAM[addr[31:2]][7:0]   <= write_data[7:0];
                    2'b01: RAM[addr[31:2]][15:8]  <= write_data[7:0];
                    2'b10: RAM[addr[31:2]][23:16] <= write_data[7:0];
                    2'b11: RAM[addr[31:2]][31:24] <= write_data[7:0];
                endcase
            end

            2'b01: begin // SH
                if (addr[1])
                    RAM[addr[31:2]] <= {
                        write_data[15:0], RAM[addr[31:2]][15:0]
                    };
                else
                    RAM[addr[31:2]] <= {
                        RAM[addr[31:2]][31:16], write_data[15:0]
                    };
            end

            2'b10: RAM[addr[31:2]] <= write_data;
            default: ;
        endcase
    
    end
end
    // Load operations
    always @(*) begin
        read_data = 32'b0;
        word = 32'b0;
        selected_byte = 8'b0;
        selected_half = 16'b0;

        if (MemRead && (addr[31:2] < 64)) begin
            word = RAM[addr[31:2]];

            case (addr[1:0])
                2'b00: selected_byte = word[7:0];
                2'b01: selected_byte = word[15:8];
                2'b10: selected_byte = word[23:16];
                2'b11: selected_byte = word[31:24];
            endcase

            if (addr[1] == 1'b0)
                selected_half = word[15:0];
            else
                selected_half = word[31:16];

            case (MemSize)
                2'b00: begin // LB / LBU
                    if (LoadUnsigned)
                        read_data = {24'b0, selected_byte};
                    else
                        read_data = {{24{selected_byte[7]}}, selected_byte};
                end

                2'b01: begin // LH / LHU
                    if (LoadUnsigned)
                        read_data = {16'b0, selected_half};
                    else
                        read_data = {{16{selected_half[15]}}, selected_half};
                end

                2'b10: read_data = word; // LW

                default: read_data = 32'b0;
            endcase
        end
    end
endmodule