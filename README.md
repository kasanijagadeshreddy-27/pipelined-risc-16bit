# 5-Stage Pipelined 16-bit RISC Processor (Verilog)

Design and simulation of a 5-stage pipelined 16-bit RISC processor in Verilog HDL. This is my final-year B.Tech (ECE) major project. The design includes data forwarding, jump handling with pipeline flush, and a 16-instruction ISA, verified in Xilinx Vivado behavioral simulation.

## Features

- 5-stage pipeline: **IF → ID → EX → MEM → WB**
- 16-bit datapath, 16 general-purpose registers
- 256 x 16 instruction memory and 256 x 16 data memory
- Data forwarding (EX/MEM and MEM/WB to EX) plus register-file bypass in ID
- Jump with pipeline flush (NOP insertion)
- Dashboard outputs for debugging: `pc_out`, `instruction_out`, `alu_result_out`, `jump_taken_out`

## Pipeline Stages

| Stage | Function |
|-------|----------|
| IF | Fetch instruction from instruction memory, increment PC |
| ID | Decode instruction, read register file, generate control signals |
| EX | ALU operation, forwarding mux, jump target calculation |
| MEM | Data memory read/write |
| WB | Write result back to register file |

## Instruction Format

```
 15      12 11       8 7        4 3        0
+----------+----------+----------+----------+
|  Opcode  |   Rd     |   Rs1    |   Rs2    |
+----------+----------+----------+----------+
```
`MVI` and `JUMP` use bits `[7:0]` as an 8-bit immediate / PC-relative offset.

## Instruction Set

| Opcode | Mnemonic | Operation |
|--------|----------|-----------|
| 0x0 | HLT / NOP | No operation |
| 0x1 | ADD | Rd = Rs1 + Rs2 |
| 0x2 | SUB | Rd = Rs1 - Rs2 |
| 0x3 | MUL | Rd = Rs1 * Rs2 |
| 0x4 | AND | Rd = Rs1 & Rs2 |
| 0x5 | OR | Rd = Rs1 \| Rs2 |
| 0x6 | XOR | Rd = Rs1 ^ Rs2 |
| 0x7 | NOT | Rd = ~Rs1 |
| 0x8 | SHL | Rd = Rs1 << 1 |
| 0x9 | SHR | Rd = Rs1 >> 1 |
| 0xA | INC | Rd = Rs1 + 1 |
| 0xB | DEC | Rd = Rs1 - 1 |
| 0xC | MVI | Rd = imm8 |
| 0xD | LOAD | Rd = Mem[Rs1] |
| 0xE | STORE | Mem[Rs1] = Rs2 |
| 0xF | JUMP | PC = PC + offset8 |

## Hazard Handling

- **Data hazards:** forwarding from EX/MEM and MEM/WB, plus register-file bypass for WB-to-ID.
- **Control hazards:** JUMP is resolved in EX; the two younger instructions in IF and ID are flushed.
- **Limitation:** no load-use stall unit yet. An instruction that uses a register loaded by the immediately preceding LOAD gets stale data.

## Repository Structure

```
pipelined-risc-16bit/
├── src/
│   └── pipelined_risc_16bit.v                  # Processor (RTL)
├── tb/
│   └── tb_pipelined_risc.v                     # Testbench
├── pipelined_risc_16bit_waveform.png           # Simulation waveform
├── pipelined_risc_16bit_console_output.png     # Register results
└── README.md
```

## Simulation

**Tool:** Xilinx Vivado 2023.1 (Behavioral Simulation)

The testbench loads a program that exercises all 16 instructions, ending with a JUMP that skips one instruction (which must be flushed), then prints the register values.

### How to run

1. Create a new Vivado project.
2. Add `src/pipelined_risc_16bit.v` as a design source.
3. Add `tb/tb_pipelined_risc.v` as a simulation source.
4. Run **Behavioral Simulation** (the testbench finishes at 470 ns).
5. Check the Tcl console for the register results.

### Results

All 15 registers match the expected values in simulation.

| Register | Instruction | Result |
|----------|-------------|--------|
| R1 | MVI | 10 |
| R2 | MVI | 5 |
| R3 | ADD | 15 |
| R4 | SUB | 5 |
| R5 | MUL | 50 |
| R6 | AND | 0 |
| R7 | OR | 15 |
| R8 | XOR | 15 |
| R9 | NOT | 65530 |
| R10 | SHL | 10 |
| R11 | SHR | 2 |
| R12 | INC | 6 |
| R13 | DEC | 4 |
| R14 | LOAD | 5 |
| R15 | Flushed instruction | 0 (never executed) |

## Waveform

![Simulation Waveform](pipelined_risc_16bit_waveform.png)

## Console Output

![Register Results](pipelined_risc_16bit_console_output.png)

## Future Work

- Load-use hazard detection and stall unit
- Conditional branch instructions
- FPGA implementation and timing analysis

## Tools Used

- Verilog HDL
- Xilinx Vivado

## Author

**kasanijagadeshreddy-27**
B.Tech, Electronics and Communication Engineering
