# RV32I Pipelined System-on-Chip
### Designing a Processor. Building a System. Connecting Hardware with Software.

<p align="center">
  <img src="https://img.shields.io/badge/ISA-RISC--V%20RV32I-blue?style=for-the-badge">
  <img src="https://img.shields.io/badge/Architecture-5--Stage%20Pipeline-orange?style=for-the-badge">
  <img src="https://img.shields.io/badge/HDL-Verilog-purple?style=for-the-badge">
  <img src="https://img.shields.io/badge/Software-C%20Language-green?style=for-the-badge">
  <img src="https://img.shields.io/badge/Simulation-Icarus%20Verilog-lightgrey?style=for-the-badge">
</p>

---

## 01 | Project Overview

This project focuses on the design and development of a custom **32-bit RISC-V RV32I Pipelined System-on-Chip (SoC)** using Verilog HDL.

What started as the implementation of a five-stage pipelined processor has gradually evolved into an integrated hardware-software development environment.

The development extends beyond the processor itself, incorporating:

- A custom RV32I five-stage pipelined CPU.
- Instruction and data memory.
- Hazard detection and data forwarding.
- Memory-mapped UART peripheral.
- UART-based simulated communication.
- A custom C-based CPU terminal.
- A C-based RV32I assembler.
- Verilog testbenches and waveform-based verification.

The central objective is to understand and implement how a processor executes instructions, interacts with memory, communicates with peripherals, and connects with software.

**This is a simulation-first hardware development project.** The processor and its peripherals are developed and verified using HDL simulation tools rather than targeting a physical FPGA board.

---

## 02 | Processor Architecture

The foundation of the SoC is a custom five-stage pipelined RV32I processor.

### Pipeline Organization

| Stage | Description | Function |
|---|---|---|
| IF | Instruction Fetch | Retrieves instructions from instruction memory |
| ID | Instruction Decode | Decodes instructions and reads source registers |
| EX | Execute | Performs ALU operations and address calculations |
| MEM | Memory Access | Handles memory and memory-mapped peripheral transactions |
| WB | Write Back | Updates the destination register |

### Core Hardware Components

| Component | Responsibility |
|---|---|
| Program Counter | Maintains instruction execution address |
| Instruction Memory | Stores executable machine code |
| Register File | Provides general-purpose register storage |
| ALU | Performs arithmetic and logical operations |
| Control Unit | Generates instruction-dependent control signals |
| Immediate Generator | Extracts and constructs instruction immediates |
| Data Memory | Handles load and store operations |
| Forwarding Unit | Resolves supported data dependencies |
| Hazard Detection Unit | Detects pipeline hazards and controls stalls |

The processor uses pipeline registers to transfer instruction data and control information between stages.

Hazard detection and forwarding logic are incorporated to manage dependencies during pipelined execution.

---

## 03 | UART Peripheral and Memory-Mapped I/O

One of the major milestones in this project was extending the processor beyond standalone instruction execution.

A UART communication subsystem was implemented and integrated into the processor's memory-mapped address space.

### UART Features

- UART transmitter (TX).
- UART receiver (RX).
- Serial data transmission and reception.
- Start and stop bit handling.
- LSB-first data transmission.
- Receive synchronization.
- Baud-rate timing logic.
- Memory-mapped peripheral access.

### UART Register Map

The CPU communicates with the UART peripheral through three memory-mapped registers.

| Register | Address | Description |
|---|---|---|
| DATA | `0x10000000` | Transmit and receive data |
| STATUS | `0x10000004` | RX valid and TX busy indicators |
| CONTROL | `0x10000008` | UART control |

### Simulation Configuration

| Parameter | Value |
|---|---:|
| Clock Frequency | 100 MHz |
| Baud Rate | 100,000 |
| Clocks Per Bit | 1,000 |
| Half-Bit Period | 500 |

The UART subsystem establishes an interface through which software executing on the processor can interact with an external communication endpoint.

---

## 04 | CPU Terminal: Hardware-Software Communication

A significant development milestone was the creation of a custom **C-based CPU Terminal**.

The terminal was developed to demonstrate communication between a software application and the simulated processor through its UART peripheral.

Rather than using a physical serial port, the current implementation uses a file-based communication bridge connected to a Verilog testbench.

### Communication Workflow

1. The user enters a character in the C terminal.
2. The terminal writes the character into an input mailbox file.
3. The Verilog testbench detects the incoming data.
4. The testbench generates a UART serial frame.
5. The processor receives the character through its UART receiver.
6. The CPU executes an assembly program that echoes the received character.
7. The UART transmitter sends the response.
8. The testbench decodes the transmitted UART frame.
9. The response is written into an output mailbox file.
10. The C terminal reads and displays the returned character.

### System Communication Flow

```text
              USER
                |
                v
       +------------------+
       |   C CPU TERMINAL |
       +------------------+
                |
                v
       +------------------+
       |  INPUT MAILBOX   |
       +------------------+
                |
                v
       +------------------+
       | VERILOG TESTBENCH|
       +------------------+
                |
                v
       +------------------+
       |   UART RECEIVER  |
       +------------------+
                |
                v
       +------------------+
       |   RV32I CPU      |
       |   5-STAGE PIPELINE|
       +------------------+
                |
                v
       +------------------+
       |  UART TRANSMITTER|
       +------------------+
                |
                v
       +------------------+
       |  OUTPUT MAILBOX  |
       +------------------+
                |
                v
       +------------------+
       |   C CPU TERMINAL |
       +------------------+
                |
                v
              USER
```

**Development achievement:** The processor has been demonstrated receiving and transmitting characters through its UART subsystem, with the C terminal providing the user-facing interface.

---

## 05 | Custom RV32I Assembler

To complete the software development workflow, a custom assembler was developed in C.

The assembler translates human-readable RV32I assembly instructions into 32-bit machine-code instructions.

Its output is a hexadecimal instruction file that can be loaded directly into the processor's instruction memory.

### Supported Instruction Formats

- R-Type
- I-Type
- S-Type
- B-Type
- U-Type
- J-Type

### Current Instruction Coverage

| Category | Instructions |
|---|---|
| Arithmetic | ADD, SUB, ADDI |
| Logical | AND, OR, XOR, ANDI, ORI, XORI |
| Comparison | SLT, SLTU, SLTI, SLTIU |
| Shift | SLL, SRL, SRA, SLLI, SRLI, SRAI |
| Load | LB, LH, LW, LBU, LHU |
| Store | SB, SH, SW |
| Branch | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| Upper Immediate | LUI, AUIPC |
| Jump | JAL, JALR |

### Assembler Architecture

```text
       program.asm
            |
            v
    +----------------+
    |  C ASSEMBLER   |
    +----------------+
            |
            v
    +----------------+
    | INSTRUCTION    |
    | PARSER         |
    +----------------+
            |
            v
    +----------------+
    | INSTRUCTION    |
    | ENCODER        |
    +----------------+
            |
            v
    +----------------+
    | MACHINE CODE   |
    | GENERATION     |
    +----------------+
            |
            v
    +----------------+
    | instructions   |
    | .hex           |
    +----------------+
            |
            v
    +----------------+
    | INSTRUCTION    |
    | MEMORY         |
    +----------------+
            |
            v
       RV32I CPU
```

The generated `instructions.hex` file is compatible with Verilog instruction-memory initialization using `$readmemh`.

This creates a direct connection between the software development environment and the hardware execution pipeline.

*Current scope: The listed instructions are implemented in the assembler. Complete instruction-by-instruction verification against the CPU implementation is an ongoing development task. Labels, pseudo-instructions, and complete RV32I specification coverage are not currently claimed.*

---

## 06 | Simulation and Verification

Simulation is a central part of the development methodology.

Each hardware component is tested through dedicated Verilog testbenches, while GTKWave is used to inspect internal signal transitions.

### Development and Verification Tools

| Tool | Purpose |
|---|---|
| Icarus Verilog | HDL compilation and simulation |
| GTKWave | Waveform visualization |
| MinGW GCC | C application compilation |
| C Language | Assembler and CPU terminal |
| Git | Source-code version control |

### Testbench Coverage

The repository includes testbenches for:

- ALU.
- Control unit.
- Instruction memory.
- Data memory.
- Immediate generator.
- Program counter.
- Register file.
- RV32I CPU.
- Pipelined CPU.
- UART transmitter and receiver.
- UART MMIO integration.
- UART-related invalid-access and decode scenarios.

### Waveform Analysis

Simulation produces VCD (Value Change Dump) files containing signal transitions.

These files can be inspected using GTKWave to investigate:

- Clock and reset behavior.
- Program counter progression.
- Instruction execution.
- Register updates.
- Memory transactions.
- Pipeline control signals.
- UART transmission and reception.
- Peripheral interactions.

The repository includes waveform files as supporting simulation artifacts.

---

## 07 | Development Milestones

The following table summarizes the development progress.

| Subsystem | Status |
|---|---|
| RV32I datapath | Implemented |
| Five-stage pipeline | Implemented |
| ALU | Implemented |
| Control unit | Implemented |
| Register file | Implemented |
| Instruction memory | Implemented |
| Data memory | Implemented |
| Immediate generator | Implemented |
| Hazard detection unit | Implemented |
| Forwarding unit | Implemented |
| UART transmitter | Implemented |
| UART receiver | Implemented |
| UART MMIO integration | Implemented |
| C-based CPU terminal | Implemented |
| UART echo demonstration | Demonstrated in simulation |
| C-based RV32I assembler | Implemented |
| Complete assembler-to-CPU verification | In progress |
| Extended SoC peripherals | Planned |

---

## 08 | Repository Organization

```text
RISC-V-rv32i_5stage_pipelined-Processor/
│
├── RTL/
│   ├── alu.v
│   ├── control.v
│   ├── dmem.v
│   ├── forwarding_unit.v
│   ├── hazard_detection_unit.v
│   ├── imem.v
│   ├── immgen.v
│   ├── pc.v
│   ├── regfile.v
│   ├── rv32i_cpu.v
│   ├── rv32i_pipeline.v
│   ├── uart.v
│   └── uart_mmio.v
│
├── Testbench/
│   ├── alu_tb.v
│   ├── control_tb.v
│   ├── dmem_tb.v
│   ├── imem_tb.v
│   ├── immgen_tb.v
│   ├── pc_tb.v
│   ├── regfile_tb.v
│   ├── rv32i_cpu_tb.v
│   ├── rv32i_pipeline_tb.v
│   ├── uart_tb.v
│   ├── uart_rx_tb.v
│   ├── uart_mmio_tb.v
│   └── ...
│
├── Assembler/
│   ├── assembler.c
│   └── assembler.h
│
├── Terminal/
│   └── cpu_terminal.c
│
├── VCD/
│   └── Simulation waveform files
│
├── Programs/
│   ├── program.asm
│   └── instructions.hex
│
└── README.md
```

---

## 09 | Future Development

The current implementation establishes the foundation for a more complete SoC architecture.

The next development stages focus on improving functionality, integration, and verification.

### Planned Work

- Comprehensive instruction-level CPU verification.
- Automated assembler-to-hardware testing.
- Expanded memory-mapped peripheral architecture.
- GPIO peripheral development.
- Hardware timer implementation.
- Interrupt controller integration.
- Improved SoC bus architecture.
- Expanded system-level verification.

The long-term goal is to develop a more complete RISC-V SoC with a reproducible software-to-hardware execution workflow.

---

## 10 | Engineering Objective

The objective of this project is not simply to implement a processor that executes instructions.

It is to understand how the individual building blocks of a computing system interact:

- How instructions are fetched, decoded, and executed.
- How pipeline dependencies are managed.
- How memory and peripherals communicate with the CPU.
- How software interacts with hardware through memory-mapped interfaces.
- How machine code is generated and executed.
- How simulation and waveform analysis are used to validate hardware behavior.

Every subsystem contributes to the larger architecture.

From the datapath to the UART terminal, the project is being developed as an integrated hardware-software system.

---

<p align="center">

# RV32I Pipelined SoC

### From RTL to a Connected Computing System.

## THE SoC IS STILL IN PROGRESS

</p>
