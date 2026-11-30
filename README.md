# G04 — Task 04: Control Unit

## Overview

This module implements the RV16 control unit. It receives the decoded instruction ID and generates the control signals used by the processor. The module is combinational and has no clock or reset.

## Files

- `rtl/control.v` — control unit
- `tb/tb_control.v` — self-checking testbench
- `rtl/rv16_defs.vh` — instruction IDs and control definitions
- `doc/G04_README.md` — project README

## Interface

| Signal | Width | Description |
|---|---:|---|
| `id_valid` | 1 | Valid ID-stage instruction |
| `id_inst` | 32 | Instruction word |
| `id_pc` | 16 | Instruction PC |
| `inst_id` | 6 | Decoded instruction ID |
| `priv` | 2 | Current privilege mode |
| `id_exc_in` | 1 | Exception from IF |
| `id_exc_cause_in` | 4 | Incoming exception cause |
| `id_exc_tval_in` | 16 | Incoming exception value |
| `id_ctrl` | 30 | Packed control bundle |
| `imm_type` | 3 | Immediate format |
| `uses_rs1`, `uses_rs2` | 1 each | Register-use flags for hazard detection |
| `id_exc` | 1 | ID-stage exception |
| `id_exc_cause` | 4 | Exception cause |
| `id_exc_tval` | 16 | Exception value |

## Control bundle

`id_ctrl[29:0]` uses the macros in `rv16_defs.vh`. It contains register write, ALU input selection and operation, write-back selection, memory read/write and size, branch and jump controls, multiply/divide controls, CSR controls and MRET.

| Field | Purpose |
|---|---|
| `C_RF_WEN` | Register-file write enable |
| `C_A_SEL`, `C_B_SEL` | ALU input selection |
| `C_ALU_OP` | ALU operation |
| `C_WB_SEL` | Write-back source |
| `C_MEM_RD`, `C_MEM_WR` | Memory read/write |
| `C_MEM_SIZE`, `C_MEM_UNS` | Memory access size and unsigned load |
| `C_BR`, `C_BR_F3` | Branch control and condition |
| `C_JAL`, `C_JALR` | Jump controls |
| `C_MD_EN`, `C_MD_OP` | Multiply/divide enable and operation |
| `C_CSR_EN`, `C_CSR_OP` | CSR enable and operation |
| `C_MRET` | Return from machine trap |

## Instruction control table

Fields not listed remain zero. `rs1` and `rs2` show the source registers used by the instruction.

| ID | Instruction | Imm | Sources | Main control |
|---:|---|---|---|---|
| 0 | ILLEGAL | I | — | Exception: illegal instruction |
| 1 | LUI | U | — | RF write; A=ZERO, B=IMM, ALU=ADD |
| 2 | AUIPC | U | — | RF write; A=PC, B=IMM |
| 3 | JAL | J | — | RF write; JAL; A=PC, B=FOUR |
| 4 | JALR | I | rs1 | RF write; JALR; A=PC, B=FOUR |
| 5 | BEQ | B | rs1, rs2 | Branch; condition=funct3 |
| 6 | BNE | B | rs1, rs2 | Branch; condition=funct3 |
| 7 | BLT | B | rs1, rs2 | Branch; condition=funct3 |
| 8 | BGE | B | rs1, rs2 | Branch; condition=funct3 |
| 9 | BLTU | B | rs1, rs2 | Branch; condition=funct3 |
| 10 | BGEU | B | rs1, rs2 | Branch; condition=funct3 |
| 11 | LB | I | rs1 | RF write; MEM read; WB=MEM; byte |
| 12 | LH | I | rs1 | RF write; MEM read; WB=MEM; halfword |
| 13 | LBU | I | rs1 | RF write; MEM read; WB=MEM; unsigned byte |
| 14 | SB | S | rs1, rs2 | MEM write; byte |
| 15 | SH | S | rs1, rs2 | MEM write; halfword |
| 16 | ADDI | I | rs1 | RF write; A=RS1, B=IMM; ALU=ADD |
| 17 | SLTI | I | rs1 | RF write; A=RS1, B=IMM; ALU=SLT |
| 18 | SLTIU | I | rs1 | RF write; A=RS1, B=IMM; ALU=SLTU |
| 19 | XORI | I | rs1 | RF write; A=RS1, B=IMM; ALU=XOR |
| 20 | ORI | I | rs1 | RF write; A=RS1, B=IMM; ALU=OR |
| 21 | ANDI | I | rs1 | RF write; A=RS1, B=IMM; ALU=AND |
| 22 | SLLI | I | rs1 | RF write; A=RS1, B=IMM; ALU=SLL |
| 23 | SRLI | I | rs1 | RF write; A=RS1, B=IMM; ALU=SRL |
| 24 | SRAI | I | rs1 | RF write; A=RS1, B=IMM; ALU=SRA |
| 25 | ADD | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=ADD |
| 26 | SUB | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=SUB |
| 27 | SLL | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=SLL |
| 28 | SLT | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=SLT |
| 29 | SLTU | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=SLTU |
| 30 | XOR | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=XOR |
| 31 | SRL | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=SRL |
| 32 | SRA | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=SRA |
| 33 | OR | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=OR |
| 34 | AND | — | rs1, rs2 | RF write; A=RS1, B=RS2; ALU=AND |
| 35 | FENCE | — | — | No control effects |
| 36 | ECALL | — | — | Exception: cause 8 in U-mode, 11 in M-mode |
| 37 | EBREAK | — | — | Exception: cause 3; `tval=id_pc` |
| 38 | MRET | — | — | MRET in M-mode; illegal in U-mode |
| 39 | WFI | — | — | No control effects |
| 40 | CSRRW | — | rs1 | CSR write; WB=CSR; A=RS1, B=ZERO |
| 41 | CSRRS | — | rs1 | CSR set; CSR_READ if source field is zero |
| 42 | CSRRC | — | rs1 | CSR clear; CSR_READ if source field is zero |
| 43 | CSRRWI | Z | — | CSR write; WB=CSR; A=ZERO, B=IMM |
| 44 | CSRRSI | Z | — | CSR set; CSR_READ if zimm is zero |
| 45 | CSRRCI | Z | — | CSR clear; CSR_READ if zimm is zero |
| 46 | MUL | — | rs1, rs2 | RF write; MD enable; MD op=funct3 |
| 47 | MULH | — | rs1, rs2 | RF write; MD enable; MD op=funct3 |
| 48 | MULHSU | — | rs1, rs2 | RF write; MD enable; MD op=funct3 |
| 49 | MULHU | — | rs1, rs2 | RF write; MD enable; MD op=funct3 |
| 50 | DIV | — | rs1, rs2 | RF write; MD enable; MD op=funct3 |
| 51 | DIVU | — | rs1, rs2 | RF write; MD enable; MD op=funct3 |
| 52 | REM | — | rs1, rs2 | RF write; MD enable; MD op=funct3 |
| 53 | REMU | — | rs1, rs2 | RF write; MD enable; MD op=funct3 |

For JAL and JALR, the control unit selects `PC + 4` as the register write-back value. The jump target is calculated separately by the branch unit.

## Exception handling

Exception priority:

1. Incoming IF exception is passed through unchanged.
2. Illegal instruction, including MRET in U-mode: cause 2, `tval=0`.
3. EBREAK: cause 3, `tval=id_pc`.
4. ECALL: cause 8 in U-mode or 11 in M-mode, `tval=0`.

When an exception is present, the control unit clears register write, memory read/write, branch, JAL, JALR, multiply/divide enable, CSR enable and MRET.

If `id_valid=0`, the control bundle and exception outputs are cleared.

## Testbench

`tb_control.v` instantiates the module as `dut`. The `run_case` task applies inputs, creates expected outputs, waits `#1` for the combinational logic to settle, then compares the actual outputs. Mismatches are printed and counted. The testbench prints `PASS` if the error count is zero, otherwise it prints `FAIL` with the number of errors. It writes `tb_control.vcd` for GTKWave.

| Test | Coverage |
|---|---|
| T04-1 | Instruction IDs 0 through 53 |
| T04-2 | CSR operation selection for register and immediate forms |
| T04-3 | MRET in M-mode and U-mode |
| T04-4 | ECALL and EBREAK exceptions |
| T04-5 | Incoming IF exception priority |
| T04-6 | Invalid entry (`id_valid=0`) for IDs 0 through 53 |
| T04-7 | Side effects cleared during exception cases |
| T04-8 | `uses_rs1` and `uses_rs2` for representative instruction classes |

The loop from 0 to 53 inclusive tests 54 ID values.

## Running the testbench

Compile the testbench with `control.v` and `rv16_defs.vh`. Example using Icarus Verilog:

```sh
iverilog -g2001 -I rtl -o tb_control.out tb/tb_control.v rtl/control.v
vvp tb_control.out
gtkwave tb_control.vcd
```

## Layout sign-off

The supplied physical-layout screenshots show the following checks as passed:

- Magic DRC: passed, violation count 0
- LVS: passed
- Antenna check: passed

The DRC report shows `COUNT: 0`. The LVS and antenna status screenshot shows both checks as passed.


### GDS layout

![Control layout in KLayout](images/control_layout.png)

### DRC report

![DRC report showing zero violations](images/drc_report.png)

### LVS and antenna check

![LVS and antenna checks passed](images/layout_checks.png)
