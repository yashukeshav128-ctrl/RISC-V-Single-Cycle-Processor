# RISC-V Single-Cycle Processor Design and Verification

## Project Overview

Designed and implemented a RISC-V Single-Cycle Processor using Verilog/SystemVerilog, focusing on processor architecture, instruction execution, control logic, and functional verification.

The processor follows a single-cycle execution architecture in which each supported instruction completes its execution within one clock cycle.

The project also explores verification methodologies and simulation-based debugging in a Linux environment.

## Key Features

- RISC-V single-cycle processor architecture.
- Instruction fetch and decode.
- Arithmetic and logical operations.
- Register file operations.
- Load and Store instruction execution.
- Conditional branching.
- Program Counter (PC) management.
- Control unit and datapath design.
- Simulation-based functional verification.

## Instruction Verification

The following instruction operations have been tested:

| Instruction | Description | Verification |
|---|---|---|
| ADD | Addition operation | Passed |
| LOAD | Load data from memory | Tested |
| STORE | Store data into memory | Tested |
| BEQ | Branch if Equal | Passed |

### Verification Results

| Test Case | Expected Result |
|---|---|
| ADD | x3 = 30 |
| LOAD/STORE | Memory operation verification |
| BEQ | x3 = 99, PC = 20 |

## Architecture

The processor follows a single-cycle datapath architecture consisting of the following functional stages:

1. **Instruction Fetch:** Retrieves the instruction using the Program Counter.
2. **Instruction Decode:** Decodes the instruction and identifies the required operation.
3. **Register Read:** Reads the required source registers.
4. **Execution:** Performs arithmetic, logical, or branch-related operations.
5. **Memory Access:** Handles load and store operations.
6. **Write Back:** Updates the destination register when required.

## Technologies and Tools

| Category | Technologies |
|---|---|
| Hardware Description | Verilog / SystemVerilog |
| Architecture | RISC-V |
| Verification | Simulation-based verification |
| Simulation Tool | Icarus Verilog |
| Development Environment | Ubuntu 22.04.5 LTS |
| Virtualization | VMware |
| Programming | C / Verilog |
| Version Control | Git and GitHub |

## Project Structure

```text
riscv_uvm_project/
│
├── RTL/
│   └── Processor design files
│
├── Testbench/
│   └── Testbench and verification files
│
├── uvm/
│   └── UVM-related verification files
│
├── sim/
│   └── Simulation files
│
├── README.md
└── .gitignore
```

*Note: Directory names above describe the intended organization. Adjust them to match the actual repository structure.*

## Simulation Environment

The project was developed and tested in an Ubuntu 22.04.5 environment running inside VMware.

Icarus Verilog was used for RTL compilation and simulation.

Example commands:

```bash
iverilog -g2012 <source_files> <testbench_file> -o sim.vvp
```

Run the simulation:

```bash
vvp sim.vvp
```

## Learning Outcomes

- Understanding RISC-V processor architecture.
- RTL design and digital hardware implementation.
- Understanding instruction execution and datapath operations.
- Register file and memory interface concepts.
- Control-unit design.
- Functional verification and debugging.
- Linux-based hardware development workflows.
- Git-based source code management.

## Future Enhancements

- Expand instruction support towards complete RV32I compatibility.
- Improve constrained-random verification.
- Develop comprehensive SystemVerilog assertions (SVA).
- Enhance UVM-based verification.
- Perform synthesis and timing analysis.
- Explore FPGA implementation.

## Author

**Yashwanth H K**

Electronics and Communication Engineering

**GitHub:** [@yashukeshav128-ctrl](https://github.com/yashukeshav128-ctrl)

---

*This project is part of my continuous learning journey in RISC-V architecture, digital design, RTL development, and semiconductor verification.*
