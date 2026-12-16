# RISC-V Single-Cycle Processor with SRAM Integration

## Project Overview

Designed and verified a RISC-V single-cycle processor using Verilog/SystemVerilog.

Extended the original processor by integrating a synchronous SRAM subsystem with an FSM-based memory controller, followed by functional verification and SKY130HD physical-design implementation.

The original CPU RTL is preserved separately.

## Original Processor Features

- Instruction fetch and decode.
- Arithmetic and logical operations.
- Register file operations.
- Load and store instructions.
- Conditional branching.
- Program counter management.
- ALU and control logic.

## SRAM Architecture

- 1 KB behavioral SRAM (1024 x 8 bits).
- Synchronous memory interface.
- FSM-based SRAM controller.
- Multi-cycle memory transactions.
- Byte, halfword and word accesses.
- Signed and unsigned loads.
- Little-endian data handling.
- Unaligned memory access support.
- CPU stall handling during memory transactions.
- Reset and transaction recovery verification.

**Important:** The SRAM is a behavioral model mapped to standard cells during synthesis. A dedicated hard SRAM macro has not been integrated.

## Functional Verification

Automated regression results:

| Metric | Result |
|---|---:|
| Total tests | 17 |
| Passed | 17 |
| Failed | 0 |

Verification includes:
- SRAM model and controller testing.
- Original and SRAM memory comparison.
- Exhaustive memory testing.
- Width and alignment stress testing.
- Scoreboard verification.
- Functional and cross coverage.
- Corner-case testing.
- Reset and recovery testing.
- CPU integration testing.
- Back-to-back transactions.
- Randomized testing.

Run the regression:

```bash
bash sram_experiment/run_all_tests.sh
