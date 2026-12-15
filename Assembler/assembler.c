#include <stdio.h>
#include <string.h>
#include <ctype.h>
#include <stdlib.h>
#include<windows.h>
#include<stdint.h>
#define max_operands 3
#define max_line_length 256
uint32_t encoder_I_type(uint32_t opcode, uint32_t rd, uint32_t funct3,uint32_t rs1, int32_t imm){

    uint32_t instruction=0;
    instruction |=((uint32_t)imm&0xFFF)<<20;
    instruction |=rs1<<15;
    instruction |=funct3<<12;
    instruction |=rd<<7;
    instruction |=opcode;

return instruction;
}

uint32_t encoder_R_type(uint32_t opcode,uint32_t rd,uint32_t funct3,uint32_t rs1,uint32_t rs2,uint32_t funct7 ){
    uint32_t instruction=0;
        instruction |=funct7<<25;
        instruction |=rs2<<20;
        instruction |=rs1<<15;
        instruction |=funct3<<12;
        instruction |=rd<<7;
        instruction |=opcode;
    
    return instruction;
}
uint32_t encoder_S_type(uint32_t opcode,uint32_t funct3,uint32_t rs1,uint32_t rs2,int32_t imm){
uint32_t instruction =0;
uint32_t immediate = (uint32_t)imm & 0xFFF;
instruction |= ((immediate >> 5) & 0x7F) << 25;
        instruction |=rs2<<20;
        instruction |=rs1<<15;  
        instruction |=funct3<<12;
        instruction |= (immediate & 0x1F) << 7;
        instruction |=opcode;

    return instruction;
}
uint32_t encoder_U_type( uint32_t opcode,uint32_t rd,int32_t imm){
    uint32_t instruction=0;
            instruction |=((uint32_t)imm&0xFFFFF)<<12;
            instruction |=rd<<7;
            instruction |=opcode;
return instruction;
}
uint32_t encoder_J_type(uint32_t opcode,uint32_t rd,int32_t imm){
    uint32_t instruction=0;
    uint32_t immediate = (uint32_t)imm & 0x1FFFFF;

            instruction |= ((immediate >> 20) & 0x1) << 31;
            instruction |= ((immediate >> 1) & 0x3FF) << 21;
            instruction |= ((immediate >> 11) & 0x1) << 20;
            instruction |= ((immediate >> 12) & 0xFF) << 12;
            instruction |=rd<<7;
            instruction |=opcode;
return instruction;

}
uint32_t encoder_B_type(uint32_t opcode,uint32_t funct3,uint32_t rs1,uint32_t rs2,int32_t imm){
    uint32_t instruction=0;
         uint32_t immediate = (uint32_t)imm & 0x1FFF;

         instruction |= ((immediate >> 12) & 0x1) << 31;
         instruction |= ((immediate >> 5) & 0x3F) << 25;
         instruction |= ((immediate >> 1) & 0xF) << 8;
         instruction |= ((immediate >> 11) & 0x1) << 7;
         instruction |=rs2<<20;
         instruction |=rs1<<15;
         instruction |=funct3<<12;
         instruction |=opcode;
 return instruction;
}




int parse_register(char *text){
    if(text[0]!='x')
    {return -1;
    }
    char *endptr;
    long reg=strtol(text+1,&endptr,10); //strtol converts numeric string to integer
    if(*endptr!='\0')
    {return -1;
    }
    if(reg<0){
        return -1;

    }
    if(reg>31)
    {return -1;
    }
    return(int)reg;}

    
int parse_immediate(char *text, int32_t *value)
{
    char *endptr;

    long long number = strtoll(text, &endptr, 0);

    if(text == endptr || *endptr != '\0')
    {
        return 0;
    }

    if(number < INT32_MIN || number > INT32_MAX)
    {
        return 0;
    }

    *value = (int32_t)number;

    return 1;
}
int parse_memory_operand(char *text, int32_t *imm, int *rs1)
{
    char *open_bracket;
    char *close_bracket;

    open_bracket = strchr(text, '(');
    close_bracket = strchr(text, ')');

    if(open_bracket == NULL || close_bracket == NULL)
    {
        return 0;
    }

    if(close_bracket[1] != '\0' || close_bracket <= open_bracket)
    {
        return 0;
    }

    *open_bracket = '\0';

    if(!parse_immediate(text, imm))
    {
        return 0;
    }

    *close_bracket = '\0';

    *rs1 = parse_register(open_bracket + 1);

    if(*rs1 == -1)
    {
        return 0;
    }

    return 1;
}

    

int parse_instruction(char *line, FILE *hex_file)
{
    char *storeinstruction;
    char *operands[max_operands];

    int operand_count = 0;

    int rd;
    int rs1;
    int rs2;

    int32_t imm;

    uint32_t machine_code = 0;
    char original_line[max_line_length];
    strcpy(original_line, line);
    original_line[strcspn(original_line,"\r\n")]='\0';

    storeinstruction = strtok(line, ",");

    if(storeinstruction == NULL)
    {
        return 0;
    }

    for(operand_count = 0; operand_count < max_operands; operand_count++)
    {
        char *token = strtok(NULL, ",");

        if(token == NULL)
        {
            break;
        }

        operands[operand_count] = token;
    }

    // ADDI
    if(_stricmp(storeinstruction, "addi") == 0)
    {
        if(operand_count != 3)
        {
            return 0;
        }

        rd = parse_register(operands[0]);
        rs1 = parse_register(operands[1]);

        if(rd == -1 || rs1 == -1 || !parse_immediate(operands[2], &imm))
        {
            return 0;
        }

        if(imm < -2048 || imm > 2047)
        {
            return 0;
        }

        machine_code = encoder_I_type(0x13, rd, 0, rs1, imm);
    }

    // ADD
    else if(_stricmp(storeinstruction, "add") == 0)
    {
        if(operand_count != 3)
        {
            return 0;
        }

        rd = parse_register(operands[0]);
        rs1 = parse_register(operands[1]);
        rs2 = parse_register(operands[2]);

        if(rd == -1 || rs1 == -1 || rs2 == -1)
        {
            return 0;
        }

        machine_code = encoder_R_type(0x33, rd, 0, rs1, rs2, 0x00);
    }

    // SUB
    else if(_stricmp(storeinstruction, "sub") == 0)
    {
        if(operand_count != 3)
        {
            return 0;
        }

        rd = parse_register(operands[0]);
        rs1 = parse_register(operands[1]);
        rs2 = parse_register(operands[2]);

        if(rd == -1 || rs1 == -1 || rs2 == -1)
        {
            return 0;
        }

        machine_code = encoder_R_type(0x33, rd, 0, rs1, rs2, 0x20);
    }

    // LW
    else if(_stricmp(storeinstruction, "lw") == 0)
    {
        if(operand_count != 2)
        {
            return 0;
        }

        rd = parse_register(operands[0]);

        if(rd == -1 || !parse_memory_operand(operands[1], &imm, &rs1))
        {
            return 0;
        }

        if(imm < -2048 || imm > 2047)
        {
            return 0;
        }

        machine_code = encoder_I_type(0x03, rd, 2, rs1, imm);
    }

    // SW
    else if(_stricmp(storeinstruction, "sw") == 0)
    {
        if(operand_count != 2)
        {
            return 0;
        }

        rs2 = parse_register(operands[0]);

        if(rs2 == -1 || !parse_memory_operand(operands[1], &imm, &rs1))
        {
            return 0;
        }

        if(imm < -2048 || imm > 2047)
        {
            return 0;
        }

        machine_code = encoder_S_type(0x23, 2, rs1, rs2, imm);
    }

    // BEQ
    else if(_stricmp(storeinstruction, "beq") == 0)
    {
        if(operand_count != 3)
        {
            return 0;
        }

        rs1 = parse_register(operands[0]);
        rs2 = parse_register(operands[1]);

        if(rs1 == -1 || rs2 == -1 || !parse_immediate(operands[2], &imm))
        {
            return 0;
        }

        if(imm < -4096 || imm > 4094 || imm % 2 != 0)
        {
            return 0;
        }

        machine_code = encoder_B_type(0x63, 0, rs1, rs2, imm);
    }

    // LUI
    else if(_stricmp(storeinstruction, "lui") == 0)
    {
        if(operand_count != 2)
        {
            return 0;
        }

        rd = parse_register(operands[0]);

        if(rd == -1 || !parse_immediate(operands[1], &imm))
        {
            return 0;
        }

        if(imm < -524288 || imm > 1048575)
        {
            return 0;
        }

        machine_code = encoder_U_type(0x37, rd, imm);
    }

    // JAL
    else if(_stricmp(storeinstruction, "jal") == 0)
    {
        if(operand_count != 2)
        {
            return 0;
        }

        rd = parse_register(operands[0]);

        if(rd == -1 || !parse_immediate(operands[1], &imm))
        {
            return 0;
        }

        if(imm < -1048576 || imm > 1048574 || imm % 2 != 0)
        {
            return 0;
        }

        machine_code = encoder_J_type(0x6F, rd, imm);
    }


else if(_stricmp(storeinstruction, "and") == 0)
{
    if(operand_count != 3)
    {
        return 0;
    }

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);
    rs2 = parse_register(operands[2]);

    if(rd == -1 || rs1 == -1 || rs2 == -1)
    {
        return 0;
    }

    machine_code = encoder_R_type(0x33, rd, 7, rs1, rs2, 0x00);
}

else if(_stricmp(storeinstruction, "or") == 0)
{
    if(operand_count != 3)
    {
        return 0;
    }

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);
    rs2 = parse_register(operands[2]);

    if(rd == -1 || rs1 == -1 || rs2 == -1)
    {
        return 0;
    }

    machine_code = encoder_R_type(0x33, rd, 6, rs1, rs2, 0x00);
}
// SLL
else if(_stricmp(storeinstruction, "sll") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);
    rs2 = parse_register(operands[2]);

    if(rd == -1 || rs1 == -1 || rs2 == -1) return 0;

    machine_code = encoder_R_type(0x33, rd, 1, rs1, rs2, 0x00);
}

// SLT
else if(_stricmp(storeinstruction, "slt") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);
    rs2 = parse_register(operands[2]);

    if(rd == -1 || rs1 == -1 || rs2 == -1) return 0;

    machine_code = encoder_R_type(0x33, rd, 2, rs1, rs2, 0x00);
}

// SLTU
else if(_stricmp(storeinstruction, "sltu") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);
    rs2 = parse_register(operands[2]);

    if(rd == -1 || rs1 == -1 || rs2 == -1) return 0;

    machine_code = encoder_R_type(0x33, rd, 3, rs1, rs2, 0x00);
}

// XOR
else if(_stricmp(storeinstruction, "xor") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);
    rs2 = parse_register(operands[2]);

    if(rd == -1 || rs1 == -1 || rs2 == -1) return 0;

    machine_code = encoder_R_type(0x33, rd, 4, rs1, rs2, 0x00);
}

// SRL
else if(_stricmp(storeinstruction, "srl") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);
    rs2 = parse_register(operands[2]);

    if(rd == -1 || rs1 == -1 || rs2 == -1) return 0;

    machine_code = encoder_R_type(0x33, rd, 5, rs1, rs2, 0x00);
}

// SRA
else if(_stricmp(storeinstruction, "sra") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);
    rs2 = parse_register(operands[2]);

    if(rd == -1 || rs1 == -1 || rs2 == -1) return 0;

    machine_code = encoder_R_type(0x33, rd, 5, rs1, rs2, 0x20);
}

// SLLI
else if(_stricmp(storeinstruction, "slli") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);

    if(rd == -1 || rs1 == -1 || !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < 0 || imm > 31) return 0;

    machine_code = encoder_I_type(0x13, rd, 1, rs1, imm);
}

// SRLI
else if(_stricmp(storeinstruction, "srli") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);

    if(rd == -1 || rs1 == -1 || !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < 0 || imm > 31) return 0;

    machine_code = encoder_I_type(0x13, rd, 5, rs1, imm);
}

// SRAI
else if(_stricmp(storeinstruction, "srai") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);

    if(rd == -1 || rs1 == -1 || !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < 0 || imm > 31) return 0;

    uint32_t shift_immediate = 0x400 | (uint32_t)imm;

    machine_code = encoder_I_type(0x13, rd, 5, rs1, shift_immediate);
}
// SLTI
else if(_stricmp(storeinstruction, "slti") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);

    if(rd == -1 || rs1 == -1 ||
       !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x13, rd, 2, rs1, imm);
}

// SLTIU
else if(_stricmp(storeinstruction, "sltiu") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);

    if(rd == -1 || rs1 == -1 ||
       !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x13, rd, 3, rs1, imm);
}

// XORI
else if(_stricmp(storeinstruction, "xori") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);

    if(rd == -1 || rs1 == -1 ||
       !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x13, rd, 4, rs1, imm);
}

// ORI
else if(_stricmp(storeinstruction, "ori") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);

    if(rd == -1 || rs1 == -1 ||
       !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x13, rd, 6, rs1, imm);
}

// ANDI
else if(_stricmp(storeinstruction, "andi") == 0)
{
    if(operand_count != 3) return 0;

    rd = parse_register(operands[0]);
    rs1 = parse_register(operands[1]);

    if(rd == -1 || rs1 == -1 ||
       !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x13, rd, 7, rs1, imm);
}
// LB
else if(_stricmp(storeinstruction, "lb") == 0)
{
    if(operand_count != 2) return 0;

    rd = parse_register(operands[0]);

    if(rd == -1 || !parse_memory_operand(operands[1], &imm, &rs1))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x03, rd, 0, rs1, imm);
}

// LH
else if(_stricmp(storeinstruction, "lh") == 0)
{
    if(operand_count != 2) return 0;

    rd = parse_register(operands[0]);

    if(rd == -1 || !parse_memory_operand(operands[1], &imm, &rs1))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x03, rd, 1, rs1, imm);
}

// LBU
else if(_stricmp(storeinstruction, "lbu") == 0)
{
    if(operand_count != 2) return 0;

    rd = parse_register(operands[0]);

    if(rd == -1 || !parse_memory_operand(operands[1], &imm, &rs1))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x03, rd, 4, rs1, imm);
}

// LHU
else if(_stricmp(storeinstruction, "lhu") == 0)
{
    if(operand_count != 2) return 0;

    rd = parse_register(operands[0]);

    if(rd == -1 || !parse_memory_operand(operands[1], &imm, &rs1))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x03, rd, 5, rs1, imm);
}
// SB
else if(_stricmp(storeinstruction, "sb") == 0)
{
    if(operand_count != 2) return 0;

    rs2 = parse_register(operands[0]);

    if(rs2 == -1 || !parse_memory_operand(operands[1], &imm, &rs1))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_S_type(0x23, 0, rs1, rs2, imm);
}

// SH
else if(_stricmp(storeinstruction, "sh") == 0)
{
    if(operand_count != 2) return 0;

    rs2 = parse_register(operands[0]);

    if(rs2 == -1 || !parse_memory_operand(operands[1], &imm, &rs1))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_S_type(0x23, 1, rs1, rs2, imm);
}
// BNE
else if(_stricmp(storeinstruction, "bne") == 0)
{
    if(operand_count != 3) return 0;

    rs1 = parse_register(operands[0]);
    rs2 = parse_register(operands[1]);

    if(rs1 == -1 || rs2 == -1 || !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -4096 || imm > 4094 || imm % 2 != 0) return 0;

    machine_code = encoder_B_type(0x63, 1, rs1, rs2, imm);
}

// BLT
else if(_stricmp(storeinstruction, "blt") == 0)
{
    if(operand_count != 3) return 0;

    rs1 = parse_register(operands[0]);
    rs2 = parse_register(operands[1]);

    if(rs1 == -1 || rs2 == -1 || !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -4096 || imm > 4094 || imm % 2 != 0) return 0;

    machine_code = encoder_B_type(0x63, 4, rs1, rs2, imm);
}

// BGE
else if(_stricmp(storeinstruction, "bge") == 0)
{
    if(operand_count != 3) return 0;

    rs1 = parse_register(operands[0]);
    rs2 = parse_register(operands[1]);

    if(rs1 == -1 || rs2 == -1 || !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -4096 || imm > 4094 || imm % 2 != 0) return 0;

    machine_code = encoder_B_type(0x63, 5, rs1, rs2, imm);
}

// BLTU
else if(_stricmp(storeinstruction, "bltu") == 0)
{
    if(operand_count != 3) return 0;

    rs1 = parse_register(operands[0]);
    rs2 = parse_register(operands[1]);

    if(rs1 == -1 || rs2 == -1 || !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -4096 || imm > 4094 || imm % 2 != 0) return 0;

    machine_code = encoder_B_type(0x63, 6, rs1, rs2, imm);
}

// BGEU
else if(_stricmp(storeinstruction, "bgeu") == 0)
{
    if(operand_count != 3) return 0;

    rs1 = parse_register(operands[0]);
    rs2 = parse_register(operands[1]);

    if(rs1 == -1 || rs2 == -1 || !parse_immediate(operands[2], &imm))
        return 0;

    if(imm < -4096 || imm > 4094 || imm % 2 != 0) return 0;

    machine_code = encoder_B_type(0x63, 7, rs1, rs2, imm);
}
// AUIPC
else if(_stricmp(storeinstruction, "auipc") == 0)
{
    if(operand_count != 2) return 0;

    rd = parse_register(operands[0]);

    if(rd == -1 || !parse_immediate(operands[1], &imm))
        return 0;

    if(imm < -524288 || imm > 1048575) return 0;

    machine_code = encoder_U_type(0x17, rd, imm);
}
// JALR
else if(_stricmp(storeinstruction, "jalr") == 0)
{
    if(operand_count != 2) return 0;

    rd = parse_register(operands[0]);

    if(rd == -1 || !parse_memory_operand(operands[1], &imm, &rs1))
        return 0;

    if(imm < -2048 || imm > 2047) return 0;

    machine_code = encoder_I_type(0x67, rd, 0, rs1, imm);
}
    else
    {
        printf("UNKNOWN INSTRUCTION: %s\n", storeinstruction);
        return 0;
    }

    fprintf(hex_file, "%08X //%s\n", (unsigned int)machine_code,original_line);

    printf("%08X\n //%s",(unsigned int)machine_code,original_line);

    return 1;
}



int main()
{
    SetConsoleOutputCP(CP_UTF8);
    SetConsoleCP(CP_UTF8);

    FILE *input;
    FILE *hex_file;

    char line[max_line_length];

    int conversion_success = 1;

    input = fopen("program.asm", "w");

    if(input == NULL)
    {
        printf("ERROR OPENING program.asm\n");
        return 1;
    }
 
    printf("ENTER YOUR RV32I INSTRUCTIONS 🥰  🥹   🥹   🥹\n");
    printf("TYPE END TO FINISH  ☠️\n\n");

    while(1)
    {
        printf("ASM: ");

        if(fgets(line, sizeof(line), stdin) == NULL)
        {
            break;
        }

        line[strcspn(line, "\r\n")] = '\0';

        if(_stricmp(line, "END") == 0)
        {
            break;
        }

        fprintf(input, "%s\n", line);
    }

    fclose(input);

    printf("\nASSEMBLY FILE CREATED  🥳\n");

    input = fopen("program.asm", "r");

    if(input == NULL)
    {
        printf("ERROR OPENING program.asm FOR READING   😞  🤔  😥  🫤\n");
        return 1;
    }

    hex_file = fopen("instructions.hex", "w");

    if(hex_file == NULL)
    {
        printf("ERROR CREATING instructions.hex   😞  🤔  😥  🫤\n");
        fclose(input);
        return 1;
    }

    while(fgets(line, sizeof(line), input) != NULL)
    {
        line[strcspn(line, "\r\n")] = '\0';

        if(line[0] == '\0' || line[0] == '#')
        {
            continue;
        }

        if(parse_instruction(line, hex_file) == 0)
        {
            printf("ASSEMBLY ERROR: %s\n", line);
            conversion_success = 0;
        }
    }

    fclose(input);
    fclose(hex_file);

    if(conversion_success == 1)
    {
        printf("\nASSEMBLY CONVERSION SUCCESSFUL!\n");
        printf("instructions.hex CREATED SUCCESSFULLY!\n");
    }
    else
    {
        printf("\nCONVERSION FAILED. CHECK YOUR ASSEMBLY.\n");
    }

    return 0;
}


