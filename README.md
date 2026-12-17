# Advanced Synchronous FIFO in Verilog

A parameterized, single-clock FIFO RTL design with occupancy tracking, programmable status thresholds, error indicators, and simultaneous read/write support. Designed and simulated with Xilinx ISE 14.7 / ISim for a Spartan-6 FPGA target.

## Design configuration

| Parameter | Default |
|---|---:|
| Data width | 8 bits |
| FIFO depth | 16 words |
| Storage capacity | 128 bits (16 bytes) |
| Almost-full threshold | 14 words |
| Almost-empty threshold | 2 words |
| Clocking | Single synchronous clock |
| Reset | Active-high, synchronous |

The RTL exposes `ADDR_WIDTH` and `COUNT_WIDTH` parameters as well. When changing `DEPTH`, configure these widths consistently:
- `ADDR_WIDTH = ceil(log2(DEPTH))`
- `COUNT_WIDTH = ceil(log2(DEPTH + 1))`

The provided defaults are configured for depth 16.

## Features

- Parameterized memory width and depth.
- Separate circular read and write pointers.
- Occupancy counter.
- Full, empty, almost-full and almost-empty flags.
- Overflow and underflow pulse indicators for rejected requests.
- One-cycle `data_valid` indication on an accepted read.
- Simultaneous read and write support.
- Read-and-replace behaviour when full and both read/write requests are accepted.
- No empty-FIFO fall-through bypass.

## Interface

### Inputs

| Signal | Description |
|---|---|
| `clk` | FIFO clock |
| `rst` | Active-high synchronous reset |
| `wr_en` | Write request |
| `rd_en` | Read request |
| `data_in` | Input data bus |

### Outputs

| Signal | Description |
|---|---|
| `data_out` | Registered read data; holds its previous value when no read is accepted |
| `full` | Asserted when occupancy equals depth |
| `empty` | Asserted when occupancy is zero |
| `almost_full` | Asserted when occupancy is at or above the configured threshold |
| `almost_empty` | Asserted when occupancy is at or below the configured threshold |
| `overflow` | One-cycle pulse when a write request is rejected |
| `underflow` | One-cycle pulse when a read request is rejected |
| `data_valid` | One-cycle pulse when a read is accepted |
| `data_count` | Number of valid words stored |

## Transaction policy

- A write is accepted when requested and either the FIFO is not full or a read is accepted on the same cycle.
- A read is accepted when requested and the FIFO is not empty.
- With both requests asserted at a normal occupancy, both operations are accepted and occupancy is unchanged.
- When full, simultaneous read/write is accepted: the oldest word is returned and the newly written word replaces it.
- When empty, simultaneous read/write accepts the write but rejects the read; `underflow` pulses. The newly written word can be read on a later cycle.
- A rejected write/read does not advance its corresponding pointer.

The memory read is registered. The testbench checks the old word on a full simultaneous read/write operation, matching the RTL simulation behaviour.

## Verification

The self-checking testbench uses a smaller configuration to exercise boundary conditions quickly:

| Parameter | Testbench value |
|---|---:|
| Data width | 8 bits |
| Depth | 4 words |
| Address width | 2 bits |
| Count width | 3 bits |
| Almost-full threshold | 3 |
| Almost-empty threshold | 1 |

**ISim result: 18 checks passed, 0 failed.**

The directed checks cover reset, underflow and pulse clearing, writes, almost-full and full indication, overflow rejection, full simultaneous read/write replacement, FIFO ordering, empty simultaneous read/write, return to empty, and normal simultaneous read/write.

See [the recorded simulation output](simulation/test_results.txt) and [the waveform screenshot](simulation/fifo_waveform.webp).

## Synthesis

Synthesized with Xilinx ISE 14.7 XST for **Spartan-6 XC6SLX9-2-TQG144** using the default 16 × 8 configuration.

| Resource / result | Reported value |
|---|---:|
| Slice LUTs | 41 |
| Slice registers | 24 |
| LUTs used as memory | 8 |
| Inferred memory | 1 × 16 × 8 dual-port distributed RAM |
| Synthesis errors | 0 |
| Synthesis warnings | 0 |

XST inferred the RTL memory array as a 16-word × 8-bit dual-port RAM and selected distributed RAM (LUT-based memory), rather than dedicated block RAM, for this small memory.

The XST report also lists a **synthesis timing estimate** of 4.939 ns (202.470 MHz). This is not a post-place-and-route timing result and must not be treated as timing closure. No post-route timing result is included in this repository.

An extracted XST synthesis summary is in [synthesis/synthesis_report.txt](synthesis/synthesis_report.txt).

## Repository layout

```text
rtl/          Synthesizable FIFO RTL
testbench/    Self-checking Verilog testbench
simulation/   ISim output and waveform evidence
synthesis/    Xilinx XST synthesis summary
```

## Tools

- Verilog HDL
- Xilinx ISE 14.7
- Xilinx ISim
- Xilinx XST
- Spartan-6 FPGA family

## Possible future extensions

- Derive pointer and counter widths automatically for supported FIFO depths.
- Add randomized and longer-sequence verification.
- Explore a block-RAM-oriented implementation and compare inference.
- Build an asynchronous FIFO with Gray-code pointers and clock-domain crossing verification.
- Run place-and-route and review post-route timing.

---
Project: Advanced Synchronous FIFO  
HDL: Verilog  
Target: Spartan-6 XC6SLX9
