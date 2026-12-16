# RISC-V Processor with SRAM Integration

## Overview
Integration of a synchronous SRAM subsystem into a RISC-V single-cycle processor, followed by functional verification and SKY130HD physical design.

The original CPU RTL is preserved separately.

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
- Reset recovery support.

Note: The SRAM is a behavioral model mapped to standard cells. A dedicated hard SRAM macro has not been integrated.

## Verification Results

Automated regression:
- Total tests: 17
- Passed: 17
- Failed: 0

Includes exhaustive memory testing, scoreboard verification, functional coverage, cross coverage, corner cases, reset testing, CPU integration and randomized testing.

Run using:

```bash
bash sram_experiment/run_all_tests.sh
