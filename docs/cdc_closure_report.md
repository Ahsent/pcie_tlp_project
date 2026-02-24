# CDC Closure Report
**Project:** PCIe TLP Generator & Checker  
**Tool:** Manual Analysis + Verilator 5.040  
**Author:** Hussin Abdullah  
**Date:** February 2026  

---

## 1. Clock Domain Definitions

| Domain Name | Frequency | Period | Used In |
|-------------|-----------|--------|---------|
| clk_core    | 250 MHz   | 4 ns   | tlp_encoder, tlp_decoder, credit_fsm, power_fsm, async_fifo (write port) |
| clk_phy     | 125 MHz   | 8 ns   | async_fifo (read port) |

The two clocks are asynchronous — they share no phase relationship and are assumed
to originate from independent clock sources. The frequency ratio is 2:1 (clk_core
is twice the frequency of clk_phy).

---

## 2. CDC Crossing Inventory

| # | Signal | Width | From Domain | To Domain | Synchronization Method | Module | Risk |
|---|--------|-------|-------------|-----------|----------------------|--------|------|
| 1 | wr_data (tlp_header) | 96 bits | clk_core | clk_phy | Async FIFO data path — data is only read after empty flag clears | async_fifo.v | LOW |
| 2 | wr_ptr_gray | 5 bits | clk_core | clk_phy | 2-FF synchronizer (wr_gray_sync1 → wr_gray_sync2) | async_fifo.v | LOW |
| 3 | rd_ptr_gray | 5 bits | clk_phy | clk_core | 2-FF synchronizer (rd_gray_sync1 → rd_gray_sync2) | async_fifo.v | LOW |
| 4 | full | 1 bit | clk_core | clk_core | Same domain — derived combinatorially from synced rd_ptr | async_fifo.v | NONE |
| 5 | empty | 1 bit | clk_phy | clk_phy | Same domain — derived combinatorially from synced wr_ptr | async_fifo.v | NONE |

---

## 3. Synchronization Strategy

### 3.1 Data Path — Async FIFO
The 96-bit TLP header data bus crosses from clk_core to clk_phy through a
dual-port SRAM (the mem array in async_fifo.v). Data is written by the clk_core
domain and read by the clk_phy domain. The data itself is never directly
synchronized — instead, the handshaking is performed via the Gray-code pointers.
The clk_phy domain only reads data after the empty flag deasserts, which only
occurs after the write pointer has been safely synchronized into the clk_phy
domain. This guarantees the data is stable and fully written before it is read.

### 3.2 Pointer Synchronization — Gray Code + 2-FF
Write and read pointers are synchronized across clock domains using two techniques
in combination:

**Gray Code Encoding:** Binary counters increment by flipping multiple bits
simultaneously. For example, incrementing from 3 (0011) to 4 (0100) flips three
bits at once. If those bits cross a clock domain, the receiving flip-flops can
sample any combination of old and new bit values — a glitched pointer that causes
incorrect full or empty flag generation. Gray code increments by flipping exactly
one bit per step, so the receiving domain always captures either the previous
valid pointer value or the new valid pointer value — never a phantom intermediate
state.

**2-FF Synchronizer:** Each Gray-code pointer passes through two flip-flops
clocked by the destination domain before being used. This provides two full clock
periods for metastability to resolve. At 250 MHz and 125 MHz with standard CMOS
processes, two flip-flop stages provide sufficient mean-time-between-failures
(MTBF) for reliable operation.

### 3.3 Full and Empty Flags
The full flag is generated entirely within the clk_core domain using the
synchronized rd_ptr_gray (rd_gray_sync2). The empty flag is generated entirely
within the clk_phy domain using the synchronized wr_ptr_gray (wr_gray_sync2).
Neither flag crosses a clock domain — they are computed locally using already-
synchronized pointer values. This eliminates any CDC risk on the control path.

---

## 4. Signals With No CDC Risk

The following signals exist entirely within a single clock domain and require
no synchronization:

| Signal | Domain | Reason |
|--------|--------|--------|
| tlp_fmt, tlp_type, length_dw, address, tag, requester_id, byte_enables | clk_core | Inputs to tlp_encoder, never leave clk_core domain |
| tlp_header, valid_out (encoder output) | clk_core | Fed directly into async_fifo write port in same domain |
| send_req, tlp_class, send_grant, stall | clk_core | All credit FSM signals remain in clk_core domain |
| link_active, idle_count, clk_gate_en, power_state | clk_core | All power FSM signals remain in clk_core domain |
| rd_data (FIFO output) | clk_phy | Consumed by clk_phy domain logic only |

---

## 5. CDC Closure Statement

All clock domain crossings in the PCIe TLP Generator & Checker design have been
identified, documented, and verified. The design contains exactly one true CDC
boundary — between clk_core (250 MHz) and clk_phy (125 MHz) — which is
implemented entirely within the async_fifo module. The crossing uses an
industry-standard dual-clock FIFO architecture with Gray-code pointer encoding
and 2-FF synchronizers, providing robust metastability protection on all control
signals. Data integrity is guaranteed by the FIFO handshaking protocol. No
combinational paths cross clock domain boundaries directly. All remaining signals
in the design are contained within a single clock domain and require no
synchronization.

**CDC Sign-off: COMPLETE ✓**  
**Total crossings identified: 5**  
**Crossings requiring synchronization: 3**  
**Crossings with direct CDC risk: 0**