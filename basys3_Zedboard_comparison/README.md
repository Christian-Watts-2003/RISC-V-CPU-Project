# Basys 3 and ZedBoard FPGA comparison

This project compares the same RV32I-subset multicycle processor and wrapper
on the Basys 3 Artix-7 and the ZedBoard Zynq-7000 programmable logic. It has
no UART, trace reporter, performance counters, CPU divider, or board test
controls. `uart_version/` at the repository root retains the original project.

The wrapper contains instruction and data memories, and folds the CPU's
observable signals into eight output bits. These outputs are not a pass/fail
interface. They prevent the design from being entirely unobservable, but do
not guarantee that Vivado retains every internal signal. Inspect the
synthesized hierarchy, utilization and optimization messages; check that
the CPU and memory logic are present in each run. Wrapper logic and memories
are included in the resource and timing results.

## Files and variants

Use only this folder's `rtl/*.sv` and `comparison_top.v` as design sources.
Select `comparison_top` as the synthesis top. Add
`sim/test_programs/basys3_rv32i_edgecase.hex` as a memory initialization file
and set `IMEM_FILE` in `comparison_top.v` to its **full path on your machine**
(including the filename). Verify the synthesis log for missing-file and
`$readmemh` warnings on every run. An empty ROM invalidates the comparison.

Set `PREDECODE` and `OR_SELECT` in the `comparison_top.v` header or as Vivado
top-level generics:

| Configuration | PREDECODE | OR_SELECT |
|---|---:|---:|
| Baseline | 0 | 0 |
| Predecode only | 1 | 0 |
| OR selection only | 0 | 1 |
| Both | 1 | 1 |

Predecode moves the existing full decoder into fetch and registers its
control signals; it adds no stage. OR selection replaces selected result
muxes with masked OR logic. The variants are inspired by the cited paper,
not identical implementations. Neither intentionally changes cycle counts.

## Vivado simulation

Run these separately, using the RTL and wrapper from this folder:

1. Add `sim/multicycle_tb.sv` and set `multicycle_tb` as simulation top. It
   checks all four cores, including pauses and memory waits. The expected
   final line is `PASS all four variants: 45 retirements, 5 reads, 3 writes`.
2. Add `sim/comparison_tb.sv` and set `comparison_tb` as simulation top. Set
   its `IMEM_FILE` parameter to the full path of the same HEX image before
   running. It instantiates four wrappers and checks their output signatures
   and program PASS/FAIL stores. The expected final line is
   `PASS comparison wrapper: all four program results`.

The signatures can collide and do not replace the core testbench. A missing
or incorrect image can cause a warning or timeout; verify both the log and
the final PASS lines. The testbench timeout is 10,000 clock cycles. Simulations
must be run locally in Vivado.

## Implementation

Create separate Vivado projects or runs for the two parts:

| Target | Vivado part | XDC |
|---|---|---|
| Basys 3 | `xc7a35tcpg236-1` | `constraints/basys3.xdc` |
| ZedBoard | `xc7z020clg484-1` | `constraints/zedboard.xdc` |

Confirm the selected part and speed grade against your target or the paper.
The ZedBoard pin and I/O-standard choices use the supplied
[ZedBoard master XDC](https://github.com/Digilent/digilent-xdc/blob/master/Zedboard-Master.xdc).
Its button is in adjustable-voltage bank 34; `LVCMOS18` assumes the master
XDC's default 1.8 V setting. These projects are intended for implementation
reports, not board testing.

Both XDC files constrain `clk` to 10 ns and false-path the external reset and
observation ports; external I/O timing is not evaluated. All internal clocked
paths should be checked for missing constraints. Select exactly one XDC per
target. Use the same image, source files, Vivado version, run strategies and
other settings for all eight runs; reset synthesis and implementation after
changing a parameter. Run through route, open the implemented design, and
save timing summary, utilization and clock reports for each run. Record the
part, parameter settings, ROM-load status, failing endpoints and unconstrained
paths. Compare each optimized variant with its baseline on the same device.
The common 10 ns target is not a measured maximum frequency.

Reports previously obtained using the UART wrapper include different logic and
must not be mixed into this project's comparison table. No claim of ZedBoard
hardware testing follows from selecting its FPGA part in Vivado.
