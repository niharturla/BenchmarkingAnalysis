# Low-Level Performance Benchmark Tool

A complete x86-64 NASM project that benchmarks several low-level algorithms by reading the CPU timestamp counter before and after repeated runs.

The executable is pure Assembly: `_start` is the entry point, output uses Linux `write` and `exit` syscalls, and all benchmarked algorithms plus timing logic are written in NASM syntax.

## What It Benchmarks

| Algorithm | What it does |
| --- | --- |
| Linear search | Scans the array from left to right until it finds the target. |
| Binary search | Searches a sorted array by repeatedly halving the search range. |
| Bubble sort | Repeatedly swaps adjacent out-of-order values. |
| Insertion sort | Builds a sorted prefix by shifting larger values right. |
| Memory copy loop | Copies bytes from one buffer to another with an explicit load/store loop. |

## CPU Cycle Counting

CPU cycle counting measures elapsed processor cycles instead of wall-clock time. A cycle is one tick of the CPU's internal counter. Cycle counts are useful for low-level performance work because they show the cost of instructions, memory access, branches, and loop overhead more directly than millisecond timers.

This project uses `RDTSCP`, an x86 instruction that reads the processor's timestamp counter into `EDX:EAX`. The benchmark combines those two 32-bit halves into one 64-bit value:

```asm
rdtscp
shl rdx, 32
or  rax, rdx
```

`RDTSCP` is partially serializing, and this project also uses `LFENCE` around the read to reduce measurement noise from out-of-order execution.

## Why Repeated Runs Matter

A single call is often too small to measure reliably. Branch prediction, cache state, interrupts, turbo boost, and OS scheduling can all affect a short measurement. Running each algorithm many times gives a larger total cycle count, then the benchmark divides by the number of iterations to estimate average cycles per execution.

For sorting benchmarks, the original unsorted data is copied into a work buffer before each sort so every iteration sorts the same input distribution. That reset work is included in the timed loop, which keeps the repeated benchmark honest and deterministic.

## Project Layout

```text
.
├── Makefile
├── README.md
├── include/
│   └── macros.inc
└── src/
    ├── algorithms.asm
    └── benchmark.asm
```

## Build And Run

Requirements:

- Linux x86-64
- NASM
- GNU `ld`
- `make`

This project intentionally targets Linux system calls and ELF64 object files. It is not meant to link or run directly on macOS or Windows without a Linux VM/container/toolchain.

Install dependencies on Debian/Ubuntu:

```bash
sudo apt update
sudo apt install nasm build-essential
```

Build:

```bash
make
```

Run:

```bash
make run
```

Clean:

```bash
make clean
```

## Example Output

Cycle counts vary by CPU, clock settings, cache state, and system load. A run may look like this:

```text
Low-Level Performance Benchmark Tool
Algorithm                 Iterations      Total cycles        Avg cycles/run
-------------------------------------------------------------------------------
Linear search             1000000                85600000                    85
Binary search             1000000                26200000                    26
Bubble sort               10000                  712000000                71200
Insertion sort            10000                  181000000                18100
Memory copy loop          200000                 104000000                  520
```

## What This Teaches

Performance is shaped by more than big-O notation:

- Memory access matters. Sequential array scans are simple and cache-friendly, but still do more work as the array grows.
- Branching matters. Search and sort algorithms contain conditional jumps that can be cheap when predicted well and expensive when mispredicted.
- Algorithm choice dominates. Binary search does far fewer comparisons than linear search on sorted data. Insertion sort often beats bubble sort on small inputs because it performs less unnecessary swapping.
- Instruction-level details matter. A byte-at-a-time memory copy is easy to understand, but modern CPUs usually perform better with wider moves or optimized instructions such as `REP MOVSB`.
- Benchmark design matters. Repeated runs, deterministic inputs, and careful timing boundaries make measurements more meaningful.

## Files To Study

- `src/benchmark.asm`: program entry point, timestamp reads, repeated benchmark loops, decimal printing, and Linux syscalls.
- `src/algorithms.asm`: beginner-commented implementations of each benchmarked algorithm.
- `include/macros.inc`: syscall constants and a small print macro.

## Notes

For the most stable results, run on an otherwise idle machine, avoid virtual machines when possible, and compare relative results rather than treating one cycle count as universal.
