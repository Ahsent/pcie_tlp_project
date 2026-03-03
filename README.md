# PCIe TLP Generator & Checker
**RTL Design | Clock Domain Crossing | Lint Closure | SystemVerilog Verification**

A synthesizable Verilog implementation of a PCIe Transaction Layer Packet (TLP)
generator and checker, designed to demonstrate ASIC design skills including
multi-clock-domain RTL, lint closure, low-power techniques, and functional verification.

---

## Key Results

| Metric | Value |
|--------|-------|
| Lint warnings | 0 (Verilator 5.040 -Wall, all 5 modules) |
| CDC crossings documented | 5 (full closure report) |
| SVA assertion violations | 0 across 12 directed TLP transactions |
| TLP types verified | Memory Read, Memory Write, Completion |
| Assertions passing | 3 (format match, address match, no decode error) |

---

## Architecture

The design consists of 5 RTL modules across 2 clock domains:
```
clk_core (250 MHz)                        clk_phy (125 MHz)
─────────────────────────────────         ──────────────────
  tlp_encoder.v                                    │
      │                                            │
      ▼                                            │
  async_fifo.v ──── CDC crossing ─────────────────▶│
      │              (Gray-code                    │
      │               2-FF sync)                   │
  tlp_decoder.v                                    │
  credit_fsm.v                                     │
  power_fsm.v                                      │
```

### Modules

**tlp_encoder.v** — Parameterized (64/128-bit) TLP header assembler. Takes individual
PCIe fields as inputs and assembles a 96-bit 3DW header. Supports Memory Read (MRd),
Memory Write (MWr), and Completion (Cpl) TLP formats.

**tlp_decoder.v** — TLP header field extractor with error detection. Decodes a 96-bit
header back to individual fields and asserts decode_err if any reserved field is
non-zero, indicating a malformed TLP.

**credit_fsm.v** — 6-state PCIe credit-based flow control FSM. Implements the PCIe
credit protocol for Posted, Non-Posted, and Completion TLP classes. States: INIT,
IDLE, CHECK_CREDIT, SEND, UPDATE_CREDIT, STALL.

**async_fifo.v** — Dual-clock asynchronous FIFO implementing the CDC boundary between
clk_core and clk_phy. Uses Gray-code pointer encoding and 2-FF synchronizers to
eliminate metastability on all control signals crossing the clock domain boundary.

**power_fsm.v** — PCIe link power state controller implementing L0, L0s, and L1
states. Asserts clk_gate_en to gate the datapath clock during idle periods, reducing
dynamic power consumption.

---

## Clock Domain Crossing

The design contains one CDC boundary between clk_core (250 MHz) and clk_phy (125 MHz),
implemented entirely in async_fifo.v.

| Signal | From | To | Method |
|--------|------|----|--------|
| tlp_header [95:0] | clk_core | clk_phy | Async FIFO data path |
| wr_ptr_gray [4:0] | clk_core | clk_phy | 2-FF synchronizer |
| rd_ptr_gray [4:0] | clk_phy | clk_core | 2-FF synchronizer |

Full details in [docs/cdc_closure_report.md](docs/cdc_closure_report.md).

---

## Lint Closure

All 5 modules verified lint-clean under Verilator 5.040 with -Wall flag.

| Module | Initial Warnings | Final Warnings |
|--------|-----------------|----------------|
| tlp_encoder.v | 3 | 0 |
| tlp_decoder.v | 2 | 0 |
| credit_fsm.v | 2 | 0 |
| async_fifo.v | 3 | 0 |
| power_fsm.v | 0 | 0 |

Full details in [docs/lint_closure_report.md](docs/lint_closure_report.md).

---

## Verification

Simulated in Questa Intel Starter FPGA Edition using a directed SystemVerilog
testbench with SVA assertions.

### Test Cases
- 3x Memory Read TLPs (lengths 1, 16, 128 DWORDs)
- 3x Memory Write TLPs (lengths 1, 16, 128 DWORDs)
- 3x Completion TLPs (lengths 1, 16, 128 DWORDs)
- 3x Boundary cases (address 0x00000000, 0xFFFFFFFC, 0xDEADBEF0)

### SVA Assertions (all passing)
- **p_fmt_match** — decoded TLP format must match encoded format
- **p_addr_match** — decoded address must match encoded address
- **p_no_err** — decode_err must never assert during valid TLP processing

### Waveform
![Simulation Waveform](docs/waveform_screenshot.png)

---

## Documentation

- [Block Specification](docs/block_spec.md)
- [CDC Closure Report](docs/cdc_closure_report.md)
- [Lint Closure Report](docs/lint_closure_report.md)
- [Waveform Screenshot](docs/waveform_screenshot.png)

---

## Tools Used

| Tool | Purpose |
|------|---------|
| Verilator 5.040 | Lint-only static analysis |
| Questa Intel Starter Edition | RTL simulation and SVA |
| Git / GitHub | Version control |
| VS Code | RTL editing |

---

## How to Run Simulation

1. Open Questa/ModelSim
2. Navigate to project folder in the transcript window
3. Run: `do sim/run_sim.do`

---

## Skills Demonstrated

- RTL design in Verilog with parameterized datapaths
- Multi-clock-domain design with async FIFO and Gray-code CDC
- Lint closure using Verilator with documented fix log
- CDC closure report following industry methodology
- SystemVerilog testbench with SVA assertions
- Low-power design: clock gating and PCIe power state FSM
- PCIe Transaction Layer protocol (TLP types, credit flow control)
- Professional documentation: block spec, lint report, CDC report

---

*Hussin Abdullah | 2026*