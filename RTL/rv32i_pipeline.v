module rv32i_pipeline(
    input clk,
    input reset,
    output wire [31:0] pc_out_port,
    output wire [31:0] instr_out_port,
    input wire [31:0] uart_rx,
    output wire [31:0] uart_tx

);
wire [31:0] pc_target;
wire [31:0] pc_out;
wire [31:0] pc_next;
wire [31:0] instruction;
wire [31:0] pc_plus_4;
wire is_jalr;

wire is_jal;
wire PCSrc;
assign pc_plus_4=pc_out+32'd4;
wire uses_rs1;
wire stall;
wire uses_rs2;
assign pc_out_port=pc_out;
assign instr_out_port=instruction;
reg ex_mem_mem_read;
assign pc_next=(PCSrc)?pc_target:pc_plus_4;
localparam [31:0] UART_BASE =32'h10000000;
localparam [31:0] UART_DATA=UART_BASE+32'h00;
localparam [31:0] UART_STATUS=UART_BASE+32'h04;
localparam [31:0] UART_CONTROL=UART_BASE+32'h08;
wire uart_selected;
reg [31:0] ex_mem_alu_result;
reg ex_mem_mem_write;
reg [31:0] ex_mem_store_data;
assign uart_selected=
(ex_mem_alu_result==UART_DATA)||(ex_mem_alu_result==UART_STATUS)||(ex_mem_alu_result==UART_CONTROL);
wire uart_write_enable=(ex_mem_mem_write && uart_selected);
wire dmem_write_enable=(ex_mem_mem_write && !uart_selected);


pc u_pc(
    .clk(clk),
    .reset(reset),
    .pc_in(pc_next),
    .pc_out(pc_out),
    .hold(stall)
);
imem u_imem(
    .a(pc_out),
    .rd(instruction)
);

reg [31:0] if_id_pc;
reg [31:0] if_id_pc_plus_4;
reg [31:0] if_id_instruction;
always @(posedge clk or posedge reset) begin
    if (reset) begin
        if_id_pc          <= 32'b0;
        if_id_instruction <= 32'h00000013; // NOP
        if_id_pc_plus_4   <= 32'b0;
    end
    else if (PCSrc) begin
        // Branch taken: flush the wrong-path instruction
        if_id_pc          <= 32'b0;
        if_id_instruction <= 32'h00000013; // NOP
        if_id_pc_plus_4   <= 32'b0;
    end
    else if (stall) begin
        // Load-use hazard: hold IF/ID registers
        if_id_pc          <= if_id_pc;
        if_id_instruction <= if_id_instruction;
        if_id_pc_plus_4   <= if_id_pc_plus_4;
    end
    else begin
        // Normal instruction capture
        if_id_pc          <= pc_out;
        if_id_instruction <= instruction;
        if_id_pc_plus_4   <= pc_out + 32'd4;
    end
end

wire [6:0] id_opcode;
wire [4:0] id_rs1;
wire [4:0] id_rs2;
wire [4:0] id_rd;
wire [2:0] id_funct3;
wire [6:0] id_funct7;

assign id_opcode=if_id_instruction[6:0];
assign id_rs1=if_id_instruction[19:15];
assign id_rs2=if_id_instruction[24:20];
assign id_rd=if_id_instruction[11:7];
assign id_funct3=if_id_instruction[14:12];
assign id_funct7=if_id_instruction[31:25];

assign uses_rs1 =
    (id_opcode == 7'b0110011) || // R-type
    (id_opcode == 7'b0010011) || // Immediate arithmetic
    (id_opcode == 7'b0000011) || // Load
    (id_opcode == 7'b0100011) || // Store
    (id_opcode == 7'b1100011) || // Branch
    (id_opcode == 7'b1100111);   // JALR

assign uses_rs2 =
    (id_opcode == 7'b0110011) || // R-type
    (id_opcode == 7'b0100011) || // Store
    (id_opcode == 7'b1100011);   // Branch


wire Branch;
wire MemToReg;
wire MemRead;
wire MemWrite;
wire ALUSrc;
wire Regwrite;
wire [1:0] ALUOp;
wire [1:0] MemSize;
wire LoadUnsigned;

control u_control(
    .opcode(id_opcode),
    .funct3(id_funct3),
    .MemRead(MemRead),
    .MemToReg(MemToReg),
    .Branch(Branch),
    .ALUOp(ALUOp),
    .ALUSrc(ALUSrc),
    .MemWrite(MemWrite),
    .RegWrite(Regwrite),
    .MemSize(MemSize),
    .LoadUnsigned(LoadUnsigned)
);
wire [31:0] id_rs1_data;
wire [31:0] id_rs2_data;
wire [31:0] wb_write_data;

wire [31:0] uart_address;
assign uart_address=ex_mem_alu_result;
wire [31:0] uart_write_data;
assign uart_write_data=ex_mem_store_data;
wire [31:0] uart_read_data;
wire uart_read_enable;
assign uart_read_enable=ex_mem_mem_read && uart_selected;


reg [4:0] ex_mem_rd;
reg ex_mem_reg_write;
reg ex_mem_is_jal;
reg mem_wb_is_jal;

reg [4:0] mem_wb_rd;
reg mem_wb_reg_write;
regfile u_regfile(
    .clk(clk),
    .rs1(id_rs1),
    .rs2(id_rs2),
    .rd(mem_wb_rd),
    .WriteData(wb_write_data),
    .ReadData1(id_rs1_data),
    .RegWrite(mem_wb_reg_write),
    .ReadData2(id_rs2_data)
);
wire [31:0] id_imm;
immgen u_immgen(
    .imm(id_imm),
    .inst(if_id_instruction)
);
reg [31:0] id_ex_pc;
reg [31:0] id_ex_pc_plus_4;
reg [31:0] id_ex_rs1_data;
reg [31:0] id_ex_rs2_data;
reg [31:0] id_ex_imm;
reg [4:0] id_ex_rs1;
reg [4:0] id_ex_rs2;
reg [4:0] id_ex_rd;
reg [2:0] id_ex_funct3;
reg [6:0] id_ex_funct7;
reg id_ex_reg_write;
reg id_ex_mem_write;
reg id_ex_mem_read;
reg [1:0] id_ex_mem_size;
reg id_ex_load_unsigned;
reg id_ex_mem_to_reg;
reg id_ex_branch;
reg id_ex_alu_src;
reg [1:0] id_ex_alu_op;
reg [6:0] id_ex_opcode;

always @(posedge clk) begin 
    if(reset) begin
        id_ex_pc<=32'd0;
        id_ex_pc_plus_4<=32'd0;
        id_ex_rs1_data<=32'd0;
        id_ex_rs2_data<=32'd0;
        id_ex_imm<=32'd0;
        id_ex_rs1<=5'd0;
        id_ex_opcode<=7'd0;
        id_ex_rs2<=5'd0;
        id_ex_rd<=5'd0;
        id_ex_funct3<=3'd0;
        id_ex_funct7<=7'd0;
        id_ex_reg_write<=1'b0;
        id_ex_mem_read<=1'b0;
        id_ex_mem_to_reg<=1'b0;
        id_ex_branch<=1'b0;
        id_ex_alu_src<=1'b0;
        id_ex_alu_op<=2'b00;
        id_ex_mem_write<=1'b0;
        id_ex_mem_size<=2'b10;
        id_ex_load_unsigned<=1'b0;
    end
    else if (PCSrc) begin
    // Insert a bubble into ID/EX after a redirect
    id_ex_pc          <= 32'd0;
    id_ex_pc_plus_4   <= 32'd0;
    id_ex_rs1_data    <= 32'd0;
    id_ex_rs2_data    <= 32'd0;
    id_ex_imm         <= 32'd0;
    id_ex_rs1         <= 5'd0;
    id_ex_rs2         <= 5'd0;
    id_ex_rd          <= 5'd0;
    id_ex_funct3      <= 3'd0;
    id_ex_funct7      <= 7'd0;
    id_ex_opcode      <= 7'b0010011; // ADDI-compatible bubble

    id_ex_reg_write   <= 1'b0;
    id_ex_mem_read    <= 1'b0;
    id_ex_mem_write   <= 1'b0;
    id_ex_mem_to_reg  <= 1'b0;
    id_ex_branch      <= 1'b0;
    id_ex_alu_src     <= 1'b0;
    id_ex_alu_op      <= 2'b00;
    id_ex_mem_size<=2'b10;
    id_ex_load_unsigned<=1'b0;
end
    else if (stall) begin
         // Insert a bubble: disable side effects
        id_ex_reg_write  <= 1'b0;
        id_ex_mem_read   <= 1'b0;
        id_ex_mem_write  <= 1'b0;
        id_ex_mem_to_reg <= 1'b0;
        id_ex_branch     <= 1'b0;
        id_ex_alu_src    <= 1'b0;
        id_ex_alu_op     <= 2'b00;
        id_ex_mem_size<=2'b10;
        id_ex_load_unsigned<=1'b0;
    end
    else begin
        id_ex_pc<=if_id_pc;
        id_ex_pc_plus_4<=if_id_pc_plus_4;
        id_ex_alu_op<=ALUOp;
        id_ex_alu_src<=ALUSrc;
        id_ex_branch<=Branch;
        id_ex_funct7<=id_funct7;
        id_ex_funct3<=id_funct3;
        id_ex_imm<=id_imm;
        id_ex_mem_read<=MemRead;
        id_ex_mem_write<=MemWrite;
        id_ex_mem_to_reg<=MemToReg;
        id_ex_rs1<=id_rs1;
        id_ex_rs2<=id_rs2;
        id_ex_rd<=id_rd;
        id_ex_rs1_data<=id_rs1_data;
        id_ex_rs2_data<=id_rs2_data;
        id_ex_reg_write<=Regwrite;
        id_ex_opcode<=id_opcode;
        id_ex_mem_size<=MemSize;
        id_ex_load_unsigned<=LoadUnsigned;
    end
end
wire [1:0] forward_a;
wire [1:0] forward_b;
reg [31:0] forward_a_value;
reg [31:0] forward_b_value;
reg [31:0] alu_operand_a;
wire [31:0] alu_opernad_b;
wire [31:0] alu_result;

wire alu_zero;
forwarding_unit u_forwarding (
    .rs1(id_ex_rs1),
    .rs2(id_ex_rs2),

    .ex_mem_rd(ex_mem_rd),
    .ex_mem_reg_write(ex_mem_reg_write),

    .mem_wb_rd(mem_wb_rd),
    .mem_wb_reg_write(mem_wb_reg_write),

    .forward_a(forward_a),
    .forward_b(forward_b)
);
always @(*) begin
    case(forward_a)
    2'b00:
    forward_a_value=id_ex_rs1_data;
    2'b10:
    forward_a_value=ex_mem_alu_result;
    2'b01:
    forward_a_value=wb_write_data;
    default:
    forward_a_value=id_ex_rs1_data;
    endcase
end
assign pc_target = is_jalr ? ((forward_a_value + id_ex_imm) & 32'hFFFFFFFE) : (id_ex_pc + id_ex_imm);
always @(*) begin
    case(forward_b)
    2'b00:
    forward_b_value=id_ex_rs2_data;
    2'b10:
    forward_b_value=ex_mem_alu_result;
    2'b01:
    forward_b_value=wb_write_data;
    default:
    forward_b_value=id_ex_rs2_data;
    endcase
end
always @(*) begin
    case(id_ex_opcode)
    7'b0010111: alu_operand_a = id_ex_pc; // AUIPC
        7'b0110111: alu_operand_a = 32'b0;     // LUI
        default:    alu_operand_a = forward_a_value;
    endcase
end

assign alu_opernad_b=id_ex_alu_src?id_ex_imm:forward_b_value;
reg [3:0] alu_control;

always @(*) begin
    case (id_ex_alu_op)
        2'b00: begin
            // Address calculation and simple operations
            alu_control = 4'b0010;
        end

        2'b01: begin
            // Branch comparison support
            alu_control = 4'b0110;
        end

        2'b10: begin
            case (id_ex_funct3)
                3'b000: begin
                    // ADD / SUB
                    if ((id_ex_opcode == 7'b0110011) &&
                        (id_ex_funct7[5]))
                        alu_control = 4'b0110;
                    else
                        alu_control = 4'b0010;
                end

                3'b001: alu_control = 4'b0011; // SLL
                3'b010: alu_control = 4'b1000; // SLT
                3'b011: alu_control = 4'b1001; // SLTU
                3'b100: alu_control = 4'b0111; // XOR
                3'b101: begin
                    // SRL / SRA
                    if (id_ex_funct7[5])
                        alu_control = 4'b0101;
                    else
                        alu_control = 4'b0100;
                end
                3'b110: alu_control = 4'b0001; // OR
                3'b111: alu_control = 4'b0000; // AND

                default: alu_control = 4'b0010;
            endcase
        end

        default: alu_control = 4'b0010;
    endcase
end

alu u_al(
    .A(alu_operand_a),
    .B(alu_opernad_b),
    .ALUControl(alu_control),
    .Result(alu_result),
    .zero(alu_zero)
);
reg branch_taken;


assign is_jal  = (id_ex_opcode == 7'b1101111);
assign is_jalr = (id_ex_opcode == 7'b1100111);

assign PCSrc =
    (id_ex_branch && branch_taken) ||
    is_jal ||
    is_jalr;

reg [31:0] ex_mem_pc_plus_4;

reg [2:0] ex_mem_funct3;
reg [1:0] ex_mem_mem_size;
reg ex_mem_load_unsigned;
reg ex_mem_mem_to_reg;


always @(posedge clk) begin
    if(reset) begin
    ex_mem_alu_result<=32'd0;
    ex_mem_store_data<=32'd0;
    ex_mem_pc_plus_4<=32'd0;
    ex_mem_rd<=5'd0;
    ex_mem_funct3<=3'd0;
    ex_mem_mem_read<=1'b0;
    ex_mem_mem_to_reg<=1'b0;
    ex_mem_reg_write<=1'b0;
    ex_mem_mem_write<=1'b0;
    ex_mem_is_jal <= 1'b0;
    ex_mem_mem_size<=2'b10;
    ex_mem_load_unsigned<=1'b0;
    end
    else begin
    ex_mem_alu_result<=alu_result;
    ex_mem_store_data<=forward_b_value;
    ex_mem_pc_plus_4<=id_ex_pc_plus_4;
    ex_mem_rd<=id_ex_rd;
    ex_mem_funct3<=id_ex_funct3;
    ex_mem_mem_read<=id_ex_mem_read;
    ex_mem_mem_to_reg<=id_ex_mem_to_reg;
    ex_mem_reg_write<=id_ex_reg_write;
    ex_mem_mem_write<=id_ex_mem_write;
    ex_mem_is_jal <=
    (id_ex_opcode == 7'b1101111) ||  // JAL
    (id_ex_opcode == 7'b1100111);    // JALR
    ex_mem_mem_size<=id_ex_mem_size;
    ex_mem_load_unsigned<=id_ex_load_unsigned;
    end   
end
wire [31:0] mem_read_data;
dmem u_dmem(
    .clk(clk),
    .MemRead(ex_mem_mem_read && !uart_selected),
    .MemWrite(dmem_write_enable),
    .MemSize(ex_mem_mem_size),
    .LoadUnsigned(ex_mem_load_unsigned),
    .addr(ex_mem_alu_result),
    .read_data(mem_read_data),
    .write_data(ex_mem_store_data)
);
reg [31:0] mem_wb_alu_result;
reg [31:0] mem_wb_mem_data;
reg[31:0] mem_wb_pc_plus_4;
reg mem_wb_mem_to_reg;

reg mem_wb_uart_read;
reg [31:0] mem_wb_uart_data;
always @(posedge clk) begin
    if(reset) begin
        mem_wb_alu_result<=32'd0;
        mem_wb_mem_to_reg<=1'b0;
        mem_wb_mem_data<=32'd0;
        mem_wb_pc_plus_4<=32'd0;
        mem_wb_reg_write<=1'b0;
        mem_wb_rd<=5'd0;
        mem_wb_is_jal <= 1'b0;
        mem_wb_uart_read<=1'b0;
        mem_wb_uart_data<=32'b0;
    end
    else begin
        mem_wb_alu_result<=ex_mem_alu_result;
        mem_wb_mem_to_reg<=ex_mem_mem_to_reg;
        mem_wb_mem_data<=mem_read_data;
        mem_wb_pc_plus_4<=ex_mem_pc_plus_4;
        mem_wb_reg_write<=ex_mem_reg_write;
        mem_wb_rd<=ex_mem_rd;
        mem_wb_is_jal <= ex_mem_is_jal;
        mem_wb_uart_read<=ex_mem_mem_read && uart_selected;
        mem_wb_uart_data<=uart_read_data;
    end
end
assign wb_write_data =
    mem_wb_is_jal ? mem_wb_pc_plus_4 :
    mem_wb_mem_to_reg ?
        (mem_wb_uart_read ?
            mem_wb_uart_data :
            mem_wb_mem_data) :
    mem_wb_alu_result;
hazard_detection_unit u_hazard(
    .id_ex_mem_read(id_ex_mem_read),
    .id_ex_rd(id_ex_rd),
    .if_id_rs1(id_rs1),
    .if_id_rs2(id_rs2),
    .uses_rs1(uses_rs1),
    .uses_rs2(uses_rs2),
    .stall(stall)
);

always @(*) begin
    case (id_ex_funct3)
        3'b000: branch_taken = (alu_operand_a == forward_b_value); // BEQ
        3'b001: branch_taken = (alu_operand_a != forward_b_value); // BNE
        3'b100: branch_taken = ($signed(alu_operand_a) < $signed(forward_b_value)); // BLT
        3'b101: branch_taken = ($signed(alu_operand_a) >= $signed(forward_b_value)); // BGE
        3'b110: branch_taken = (alu_operand_a < forward_b_value); // BLTU
        3'b111: branch_taken = (alu_operand_a >= forward_b_value); // BGEU
        default: branch_taken = 1'b0;
    endcase
end
uart_mmio #(
    .CLK_FREQ(100000000),
    .BAUD(100000)
)
 u_uart_mmio (
    .clk(clk),
    .reset(reset),
    .addr(uart_address),
    .write_data(uart_write_data),
    .write_enable(uart_write_enable),
    .read_enable(uart_read_enable),
    .read_data(uart_read_data),
    .rx(uart_rx),
    .tx(uart_tx)
);

 



























































endmodule
