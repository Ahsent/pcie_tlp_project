# Block Specification: PCIe TLP Generator & Checker
**Version:** 1.0  
**Author:** Hussin Abdullah  
**Date:** February 2026  
**Project:** PCIe Transaction Layer Packet (TLP) Generator & Checker  

---

## 1. Purpose

This block implements the Transaction Layer of a PCIe interface, responsible for assembling
and disassembling Transaction Layer Packets (TLPs). It supports Memory Read, Memory Write,
and Completion TLP types. The block operates across two clock domains — a 250 MHz core
domain and a 125 MHz PHY domain — with safe clock domain crossing via an asynchronous FIFO.
A credit-based flow control FSM enforces PCIe's credit protocol before any TLP is transmitted.
A power state FSM manages link power states (L0, L0s, L1) and gates the datapath clock during
idle periods to reduce dynamic power consumption.

---

## 2. Supported TLP Types

| TLP Type       | FMT [1:0] | Type [4:0] | Has Data | Description                        |
|----------------|-----------|------------|----------|------------------------------------|
| Memory Read    | 2'b00     | 5'b00000   | No       | Request to read from memory        |
| Memory Write   | 2'b10     | 5'b00000   | Yes      | Request to write data to memory    |
| Completion     | 2'b01     | 5'b01010   | No       | Response to a Non-Posted request   |

---

## 3. TLP Header Format (3DW, 96-bit)
```
Bits [95:80] — DW0
  [95:94] FMT        — Format field
  [93:89] Type       — TLP type
  [88]    T9         — Reserved, must be 0
  [87:85] TC         — Traffic Class (set to 000)
  [84:80] Attr/flags — Reserved, set to 0
  [73:64] Length     — Payload length in DWORDs (1–128)

Bits [79:48] — DW1
  [79:64] Requester ID — Bus/Device/Function number of requester
  [63:56] Tag          — Transaction identifier (unique per request)
  [55:48] Byte Enables — First/Last DW byte enables

Bits [47:16] — DW2
  [47:16] Address — 32-bit target memory address (must be DWORD-aligned)

Bits [15:0]  — Reserved, set to 0
```

---

## 4. Interface Signals

### 4.1 TLP Encoder (tlp_encoder.v)

| Signal         | Direction | Width | Clock Domain | Description                          |
|----------------|-----------|-------|--------------|--------------------------------------|
| clk_core       | Input     | 1     | —            | 250 MHz core clock                   |
| rst_n          | Input     | 1     | —            | Active-low synchronous reset         |
| tlp_fmt        | Input     | 2     | clk_core     | TLP format field                     |
| tlp_type       | Input     | 5     | clk_core     | TLP type field                       |
| traffic_class  | Input     | 3     | clk_core     | Traffic class (tie to 0 for basic)   |
| length_dw      | Input     | 10    | clk_core     | Payload length in DWORDs             |
| requester_id   | Input     | 16    | clk_core     | Requester Bus/Dev/Func ID            |
| tag            | Input     | 8     | clk_core     | Transaction tag                      |
| byte_enables   | Input     | 8     | clk_core     | First/Last DW byte enables           |
| address        | Input     | 32    | clk_core     | Target memory address                |
| valid_in       | Input     | 1     | clk_core     | Asserted for one cycle to encode TLP |
| tlp_header     | Output    | 96    | clk_core     | Assembled 3DW TLP header             |
| valid_out      | Output    | 1     | clk_core     | High for one cycle when header ready |

### 4.2 TLP Decoder (tlp_decoder.v)

| Signal         | Direction | Width | Clock Domain | Description                          |
|----------------|-----------|-------|--------------|--------------------------------------|
| clk_core       | Input     | 1     | —            | 250 MHz core clock                   |
| rst_n          | Input     | 1     | —            | Active-low synchronous reset         |
| tlp_header     | Input     | 96    | clk_core     | Raw 96-bit TLP header to decode      |
| valid_in       | Input     | 1     | clk_core     | Asserted when tlp_header is valid    |
| tlp_fmt        | Output    | 2     | clk_core     | Decoded format field                 |
| tlp_type       | Output    | 5     | clk_core     | Decoded type field                   |
| length_dw      | Output    | 10    | clk_core     | Decoded payload length               |
| requester_id   | Output    | 16    | clk_core     | Decoded requester ID                 |
| tag            | Output    | 8     | clk_core     | Decoded transaction tag              |
| byte_enables   | Output    | 8     | clk_core     | Decoded byte enables                 |
| address        | Output    | 32    | clk_core     | Decoded memory address               |
| valid_out      | Output    | 1     | clk_core     | High for one cycle when decode done  |
| decode_err     | Output    | 1     | clk_core     | High if reserved fields non-zero     |

### 4.3 Credit FSM (credit_fsm.v)

| Signal         | Direction | Width | Clock Domain | Description                              |
|----------------|-----------|-------|--------------|------------------------------------------|
| clk_core       | Input     | 1     | —            | 250 MHz core clock                       |
| rst_n          | Input     | 1     | —            | Active-low synchronous reset             |
| p_credits      | Input     | 8     | clk_core     | Initial Posted credits                   |
| np_credits     | Input     | 8     | clk_core     | Initial Non-Posted credits               |
| cpl_credits    | Input     | 8     | clk_core     | Initial Completion credits               |
| send_req       | Input     | 1     | clk_core     | Request to transmit a TLP                |
| tlp_class      | Input     | 2     | clk_core     | 0=Posted 1=Non-Posted 2=Completion       |
| cred_update    | Input     | 8     | clk_core     | Credit replenishment amount from receiver|
| update_valid   | Input     | 1     | clk_core     | Asserted when cred_update is valid       |
| send_grant     | Output    | 1     | clk_core     | Asserted when TLP is permitted to send   |
| stall          | Output    | 1     | clk_core     | Asserted when no credits available       |
| state_out      | Output    | 3     | clk_core     | Current FSM state (for debug)            |

### 4.4 Async FIFO (async_fifo.v)

| Signal         | Direction | Width | Clock Domain | Description                          |
|----------------|-----------|-------|--------------|--------------------------------------|
| wr_clk         | Input     | 1     | —            | Write clock (clk_core, 250 MHz)      |
| wr_rst_n       | Input     | 1     | —            | Active-low reset, write domain       |
| wr_en          | Input     | 1     | wr_clk       | Write enable                         |
| wr_data        | Input     | 96    | wr_clk       | TLP header data to write             |
| full           | Output    | 1     | wr_clk       | FIFO full flag                       |
| rd_clk         | Input     | 1     | —            | Read clock (clk_phy, 125 MHz)        |
| rd_rst_n       | Input     | 1     | —            | Active-low reset, read domain        |
| rd_en          | Input     | 1     | rd_clk       | Read enable                          |
| rd_data        | Output    | 96    | rd_clk       | TLP header data read out             |
| empty          | Output    | 1     | rd_clk       | FIFO empty flag                      |

### 4.5 Power FSM (power_fsm.v)

| Signal         | Direction | Width | Clock Domain | Description                          |
|----------------|-----------|-------|--------------|--------------------------------------|
| clk_core       | Input     | 1     | —            | 250 MHz core clock                   |
| rst_n          | Input     | 1     | —            | Active-low synchronous reset         |
| link_active    | Input     | 1     | clk_core     | High when TLP traffic is present     |
| idle_count     | Input     | 8     | clk_core     | Cycles elapsed since last TLP        |
| clk_gate_en    | Output    | 1     | clk_core     | 0 = gate datapath clock registers    |
| power_state    | Output    | 2     | clk_core     | 0=L0 1=L0s 2=L1                      |

---

## 5. Clock Domains

| Domain Name | Frequency | Source      | Used In                                      |
|-------------|-----------|-------------|----------------------------------------------|
| clk_core    | 250 MHz   | External    | tlp_encoder, tlp_decoder, credit_fsm, power_fsm, async_fifo write port |
| clk_phy     | 125 MHz   | External    | async_fifo read port                         |

---

## 6. Clock Domain Crossings

| Signal       | From     | To       | Method                  |
|--------------|----------|----------|-------------------------|
| tlp_header   | clk_core | clk_phy  | Async FIFO (data path)  |
| wr_ptr_gray  | clk_core | clk_phy  | 2-FF synchronizer       |
| rd_ptr_gray  | clk_phy  | clk_core | 2-FF synchronizer       |

---

## 7. State Machines

### 7.1 Credit FSM States

| State         | Description                                              |
|---------------|----------------------------------------------------------|
| INIT          | Load initial credit counts from input ports              |
| IDLE          | Wait for a send request                                  |
| CHECK_CREDIT  | Verify credit of the requested TLP class is non-zero     |
| SEND          | Assert send_grant, decrement credit counter              |
| UPDATE_CREDIT | Add cred_update to the appropriate credit counter        |
| STALL         | No credits available, assert stall, return to IDLE       |

### 7.2 Power FSM States

| State | Entry Condition                        | Action                        | Exit Condition       |
|-------|----------------------------------------|-------------------------------|----------------------|
| L0    | Reset or link_active assertion         | clk_gate_en = 1 (clock on)    | idle_count >= 16     |
| L0s   | idle_count >= 16 cycles                | clk_gate_en = 0 (clock gated) | link_active = 1      |
| L1    | idle_count >= 64 cycles                | clk_gate_en = 0 (clock gated) | link_active = 1      |

---

## 8. Assumptions & Limitations

- Only 3DW (32-bit address) TLP headers are supported; 4DW (64-bit address) is not implemented
- Maximum payload length is 128 DWORDs (512 bytes)
- No ECRC (End-to-End CRC) generation or checking
- No TLP prefix support
- Credit counters are 8-bit; maximum initial credit value is 255
- The async FIFO depth is 16 entries; back-pressure via the full flag must be handled upstream
- No TLP ordering rules are enforced (no ordering layer)
- clk_core and clk_phy are assumed to be asynchronous with a 2:1 frequency ratio
