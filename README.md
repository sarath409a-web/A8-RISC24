# A8-RISC24 — Custom 8-bit RISC Processor

An ARM-inspired, non-pipelined, multicycle 8-bit processor featuring a custom 24-bit Instruction Set Architecture (ISA), implemented entirely in Verilog HDL and functionally verified using AMD Vivado.

## Architecture Specifications

| Parameter                 | Specification    |
| ------------------------- | ---------------- |
| Architecture              | Harvard          |
| Datapath width            | 8 bits           |
| Instruction width         | 24 bits          |
| ISA version               | v1.3             |
| Instruction count         | 50               |
| General-purpose registers | 8                |
| Special registers         | PC, LR, SP, CPSR |
| ALU operations            | 14               |
| Barrel shifter operations | 6                |
| Instruction memory        | 256 × 24-bit     |
| Data address space        | 256 bytes        |
| Stack capacity            | 48 bytes         |
| Execution model           | Multicycle FSM   |
| HDL                       | Verilog-2001     |
| Development tool          | AMD Vivado       |

## Key Features

- Custom 50-instruction ISA
- ARM-style conditional instruction execution
- NZCV status flags
- Arithmetic and logical operations
- Integrated barrel shifter
- Extended two-word instructions
- Direct and base-relative memory addressing
- Subroutine calls and returns
- Hardware stack with overflow and underflow protection
- Memory-mapped I/O
- Illegal-instruction and memory-access fault handling
- Persistent HALT and FAULT states

## Functional Verification

| Verification stage             | Checks | Errors |
| ------------------------------ | -----: | -----: |
| Instruction Decoder            |    439 |      0 |
| Condition Evaluation           |    280 |      0 |
| Control Unit                   |    317 |      0 |
| CPU Top Integration            |    118 |      0 |
| Comprehensive ISA Verification |   2539 |      0 |
| Total                          |   3693 |      0 |

**Defined opcode coverage: 50/50 (100%)**

Verification was performed using self-checking Verilog testbenches, including arithmetic corner cases, conditional execution, memory operations, stack transactions and fault handling.

## Repository Structure

- `rtl/` — Synthesizable processor RTL
- `tb/` — Self-checking verification testbenches
- `program/` — Machine-code memory initialization files
- `docs/` — ISA reference manual
- `results/` — Simulation waveforms and verification results

## Documentation

- [ISA v1.3 Reference Manual](docs/A8_RISC24_ISA_Reference_Manual_v1.3.pdf)
- [Demonstration Program](programs/program.mem)
- [Program Map](programs/program_map.txt)


## Simulation Instructions

1. Create a new RTL project in AMD Vivado.
2. Add all Verilog files from the `rtl/` directory.
3. Add the required testbench from the `tb/` directory.
4. Include `program.mem` in the simulation working directory.
5. Set `cpu_isa_verification_tb` as the simulation top.
6. Launch Behavioral Simulation and execute `run all`.

## Simulation and Verification Results

### Comprehensive ISA Verification

2,539 checks passed with zero errors and 100% defined opcode coverage.

![ISA Verification](results/isa_verification.png)

### CPU Top Integration

118 system-level checks passed with zero errors.

![CPU Top Simulation](results/cpu_top_simulation.png)

### Control Unit Verification

317 control-unit checks passed with zero errors.

![Control Unit Simulation](results/control_unit_simulation.png)

### Control Signal Waveforms

![Control Signals](results/control_unit_signals.png)

### Execution Datapath RTL Schematic

![Execution Datapath](results/execution_datapath.png)


## Project Status

- [x] Custom ISA development
- [x] Individual RTL module design
- [x] Execution datapath integration
- [x] Multicycle control FSM
- [x] Complete CPU integration
- [x] Functional verification
- [x] All 50 defined opcodes covered
- [ ] RTL synthesis
- [ ] Resource utilization analysis
- [ ] Timing analysis
- [ ] Power analysis
- [ ] FPGA implementation

## Future Improvements

- Hardware resource optimization
- FPGA deployment
- Custom assembler
- Additional instruction extensions
- Pipelined processor architecture

## Author

Yerram Sarath Chandra

Electronics and Communication Engineering

Interests: Digital Design, RTL Design, VLSI and Computer Architecture.
