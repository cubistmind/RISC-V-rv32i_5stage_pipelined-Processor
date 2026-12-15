module control(
    input  [6:0] opcode,
    input  [2:0] funct3,

    output reg Branch,
    output reg MemRead,
    output reg MemToReg,
    output reg [1:0] ALUOp,
    output reg MemWrite,
    output reg ALUSrc,
    output reg RegWrite,

    output reg [1:0] MemSize,
    output reg LoadUnsigned
);

    always @(*) begin
        // Safe defaults
        Branch       = 1'b0;
        MemRead      = 1'b0;
        MemToReg     = 1'b0;
        ALUOp        = 2'b00;
        MemWrite     = 1'b0;
        ALUSrc       = 1'b0;
        RegWrite     = 1'b0;
        MemSize      = 2'b10;
        LoadUnsigned = 1'b0;

        case (opcode)

            // R-type
            7'b0110011: begin
                RegWrite = 1'b1;
                ALUSrc   = 1'b0;
                ALUOp    = 2'b10;
            end

            // Loads: LB, LH, LW, LBU, LHU
            7'b0000011: begin
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
                MemToReg = 1'b1;
                MemRead  = 1'b1;

                case (funct3)
                    3'b000: MemSize = 2'b00; // LB
                    3'b001: MemSize = 2'b01; // LH
                    3'b010: MemSize = 2'b10; // LW
                    3'b100: begin
                        MemSize = 2'b00;      // LBU
                        LoadUnsigned = 1'b1;
                    end
                    3'b101: begin
                        MemSize = 2'b01;      // LHU
                        LoadUnsigned = 1'b1;
                    end
                    default: begin
                        MemRead = 1'b0;
                        RegWrite = 1'b0;
                    end
                endcase
            end

            // Immediate ALU instructions
            7'b0010011: begin
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
                ALUOp    = 2'b10;
            end

            // Stores: SB, SH, SW
            7'b0100011: begin
                ALUSrc   = 1'b1;
                MemWrite = 1'b1;

                case (funct3)
                    3'b000: MemSize = 2'b00; // SB
                    3'b001: MemSize = 2'b01; // SH
                    3'b010: MemSize = 2'b10; // SW
                    default: MemWrite = 1'b0;
                endcase
            end

            // Branches
            7'b1100011: begin
                Branch = 1'b1;
                ALUOp  = 2'b01;
            end

            // LUI
            7'b0110111: begin
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
            end

            // AUIPC
            7'b0010111: begin
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
            end

            // JAL
            7'b1101111: begin
                RegWrite = 1'b1;
            end

            // JALR
            7'b1100111: begin
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
            end

            default: begin
                // All controls remain at safe defaults
            end

        endcase
    end

endmodule