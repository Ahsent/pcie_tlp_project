#Lint Closure Report
**Project:** PCIe TLP Generator & Checker
**Tool:** Verilator 5.040 --lint-only -Wall
**Author:** Hussin Abdullah
**Date:** February 2026

## Summary

| Module        | Initial Warnings | Final Warnings | Status  |
|---------------|-----------------|----------------|---------|
| tlp_encoder.v | 3               | 0              | CLEAN ✓ |
| tlp_decoder.v | 2               | 0              | CLEAN ✓ |
| credit_fsm.v  | 2               | 0              | CLEAN ✓ |
| async_fifo.v  | 3               | 0              | CLEAN ✓ |
| power_fsm.v   | 0               | 0              | CLEAN ✓ |

All 5 modules achieve lint-clean sign-off with zero warnings under Verilator -Wall.

---

## tlp_encoder.v

**Initial warnings: 3**

| # | Warning | Line | Description | Fix Applied |
|---|---------|------|-------------|-------------|
| 1 | WIDTHTRUNC | 32 | RHS generates 25 bits but target is 16 bits | Assigned each TLP header field to individual bit slices instead of concatenation |
| 2 | UNUSEDPARAM | 8 | Parameter DATA_WIDTH not used in RTL body | Wrapped with lint_off/lint_on UNUSEDPARAM; parameter retained for future 128-bit datapath expansion |
| 3 | EOFNEWLINE | 43 | Missing newline at end of file | Added newline after endmodule |

**Final warnings: 0 — CLEAN ✓**

---

## tlp_decoder.v

**Initial warnings: 2**

| # | Warning | Line | Description | Fix Applied |
|---|---------|------|-------------|-------------|
| 1 | UNUSEDSIGNAL | 9 | Bits [87:80] and [15:0] of tlp_header not read | Incorporated reserved bits into decode_err check — malformed TLP detection if any reserved field is non-zero |
| 2 | EOFNEWLINE | 42 | Missing newline at end of file | Added newline after endmodule |

**Final warnings: 0 — CLEAN ✓**

---

## credit_fsm.v

**Initial warnings: 2**

| # | Warning | Line | Description | Fix Applied |
|---|---------|------|-------------|-------------|
| 1 | CASEINCOMPLETE | 51 | tlp_class case in credit counter block missing pattern 0x3 | Added default: p_cnt <= p_cnt to the case statement |
| 2 | CASEINCOMPLETE | 63 | Main state machine case missing patterns above 3'd5 | Added default: next_state = IDLE before endcase |

**Final warnings: 0 — CLEAN ✓**

---

## async_fifo.v

**Initial warnings: 3**

| # | Warning | Line | Description | Fix Applied |
|---|---------|------|-------------|-------------|
| 1 | Syntax error | 7 | Missing comma between parameter declarations | Added comma after DATA_WIDTH parameter |
| 2 | Syntax error | 27 | WIRE keyword capitalised — not valid Verilog | Changed WIRE to lowercase wire |
| 3 | MULTIDRIVEN | 28 | wr_ptr_bin and rd_ptr_bin each driven by two separate always blocks with different clocking | Merged reset and increment logic into single always blocks per pointer |

**Final warnings: 0 — CLEAN ✓**

---

## power_fsm.v

**Initial warnings: 0**

No warnings detected on first lint run.

**Final warnings: 0 — CLEAN ✓**

---

## Lint Closure Statement

All five RTL modules in the PCIe TLP Generator & Checker project have been verified
lint-clean under Verilator 5.040 with the -Wall flag, which enables all available
warning categories. Warnings encountered during the lint process were root-caused and
fixed at the RTL level rather than suppressed, with the exception of UNUSEDPARAM on
tlp_encoder.v where the parameter is intentionally retained for planned datapath
width expansion. No lint waivers were granted for functional warnings.
