# Digital design | Streaming dot products

Three linked SystemVerilog projects explore what happens when signed data arrives faster than a consumer can take results. The circuit computes one 32-bit dot product per packet. A packet ends when the source transfers a pair with `last=1`.

**Provenance** — OpenAI Codex generated the RTL, testbench and documentation and ran the simulations. This is an independent study starting point. No FPGA implementation, timing closure or silicon results are claimed.

## 1. [Synchronous FIFO](rtl/fifo.sv)

A circular buffer stores five 17-bit words by default. Each word keeps two signed bytes together with their final-pair flag. A three-bit pointer could represent addresses 5–7, so the increment function explicitly wraps after 4. A separate count distinguishes empty from full when the pointers coincide.

With the queue full, a read can free a slot on the same edge as a write. The consumer samples the previous head. This assumes a combinational read and clocked writes. Moving to synchronous block RAM would require revisiting read latency and collision behavior.

## 2. [Signed multiply-accumulator](rtl/mac.sv)

Each accepted pair produces a signed 16-bit product. Sign extension preserves negative values when adding to the 32-bit sum. The final pair contributes to the result before the accumulator clears. Arithmetic wraps modulo 2³². For example, 131,072 consecutive products of −128 × −128 reach 2³¹ and overflow the signed range.

A pending result freezes the MAC until the consumer accepts it. The same edge can accept the next pair. This simplifies control but stalls even non-final pairs while an output waits.

## 3. [Buffered dot-product engine](rtl/dot_stream.sv)

Both interfaces transfer on a rising edge when valid and ready are high. Hold valid and payload stable while waiting. Synchronous active-high reset discards all work and overrides transfers. Ignore payload when valid is low.

Starting empty after reset, send (3, −4) and (−2, 5) as one packet, then (7, 2) as another.

| Edge | Input accepted | MAC consumes | Output accepted | State after edge |
|---|---|---|---|---|
| 1 | 3, −4 | — | — | FIFO holds first pair |
| 2 | −2, 5, last | 3, −4 | — | Partial sum −12 |
| 3 | 7, 2, last | −2, 5 | — | Result −22 valid |
| 4 | — | — | Consumer stalls | −22 held, third pair queued |
| 5 | — | 7, 2 | −22 | Result 14 valid |
| 6 | — | — | 14 | Empty |

The buffer absorbs short stalls. Sustained throughput still depends on the consumer. The ready signal propagates combinationally through both stages.

## Reproduce the checks

Install Verilator 5, GNU Make and a C++20 compiler. Run from the repository root.

```sh
make test
./obj_dir/Vtb +verilator+seed+42
./obj_dir/Vtb +verilator+seed+2026
```

With the Python distribution of Verilator use `make test VERILATOR="python -m verilator"`. Run `make clean` to remove generated build files.

[The testbench](sim/tb.sv) mirrors FIFO contents in a queue and independently computes expected packet sums from accepted inputs. It checks output stability during stalls and drains outstanding results. A directed prelude fills the queue, exercises simultaneous removal and replacement, then flushes six pending packets with reset.

### Measured simulation results

Verilator 5.054, default depth 5, 20,000 randomized cycles per run plus directed setup and drain.

| Seed | Accepted pairs | Results checked | Stalled output cycles | Full FIFO replacements |
|---|---:|---:|---:|---:|
| 1 | 11,382 | 2,746 | 8,117 | 3,562 |
| 42 | 11,310 | 2,815 | 8,288 | 3,719 |
| 2026 | 11,105 | 2,751 | 8,503 | 3,683 |

All three runs passed. The testbench assumes depth 5. Other depths and long-packet overflow remain untested.

## Experiments to extend the design

1. Parameterize the scoreboard and compare depths 2, 5 and 8 under identical input packets. Count cycles with valid input and no space.
2. Drive 131,072 maximum positive products and check the wrap boundary. Add a selectable saturating mode and compare.
3. Inject reset halfway through a packet. Verify the next result contains no contributions from before reset.
