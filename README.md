# SHA2

Hardware and software implementation of the SHA-2 hash functions SHA2-256 and SHA2-512
according to FIPS 180-4, in SystemVerilog and C++. Both are checked against
random test vectors computed by OpenSSL.

## Repository layout

```
sha2/
├── Makefile              entry point for tests, run `make help` for help
├── README.md
├── rtl/sha2.sv           the synthesizable core
├── tb/sha2_tb.sv         testbench
├── cpp/                  software implementation: sha2.cpp, sha2.h, main.cpp
├── scripts/generate.sh   writes the test vectors with OpenSSL
├── fpga/
│   ├── run.sh, run.ps1   FPGA implementation from Linux or WSL bash, or Windows PowerShell
│   ├── config.tcl        sources, variants and clock
│   ├── rtl/top.sv        registers around the core for the measurement
│   ├── vivado/           Digilent Nexys 4
│   └── quartus/          Terasic DE23-Lite
└── build/                everything generated (ignored by git)
```

## Quick start

Needs GNU make, a C++ compiler, OpenSSL, xxd and Verilator 5.

```console
git clone https://github.com/taneroksuz/sha2.git
cd sha2
make                  # new test vectors, then test the C++ code and the RTL
```

| Target | Action |
|:-------|:-------|
| `all` | `generate`, `run` and `simulate` (default) |
| `generate` | write new random test vectors: plaintext and digests |
| `compile` | compile the C++ implementation |
| `run` | check the C++ implementation against the test vectors |
| `simulate` | check the RTL against the test vectors with Verilator |
| `clean` | remove `build/` |

| Variable | Default | Meaning |
|:---------|:--------|:--------|
| `PLAINTEXT_BYTES` | `1024` | size of the plaintext, any positive number |
| `DUMP` | `0` | `1` writes the waveform `sha2_tb.vcd` |

```console
make PLAINTEXT_BYTES=64
make simulate DUMP=1
```

The test vectors and the waveform are in `build/vectors/<plaintext bytes>/`.
`run` and `simulate` keep existing test vectors, only rebuild what has changed
and fail when a result is wrong. Tool commands can be overridden, e.g.
`make simulate VERILATOR=/opt/verilator/bin/verilator`.

## Hardware implementation

`rtl/sha2.sv` is a finite state machine that computes one round per clock cycle.
The message has to be padded outside of the core.

| | SHA2-256 | SHA2-512 |
|:--|--:|--:|
| `VARIANT` | 256 | 512 |
| Block size | 64 bytes | 128 bytes |
| Clock cycles per block | 66 | 82 |

| Port | Direction | Width | Description |
|:-----|:----------|:------|:------------|
| `clk` | in | 1 | clock, rising edge |
| `rst` | in | 1 | synchronous reset, active low |
| `Data` | in | 512 / 1024 | message block, first word in the least significant bits |
| `Index` | in | 64 / 128 | `1` for the first block of a message, any other value continues it |
| `Enable` | in | 1 | starts a block, the inputs are read in this cycle |
| `Hash` | out | `VARIANT` | digest, first byte in the most significant bits, valid while `Ready` is `1` |
| `Ready` | out | 1 | `1` for one cycle when the block is finished |

## FPGA resources

Resources of the core alone after place and route with a clock constraint of
50 MHz, which all variants meet on both boards.

### Digilent Nexys 4

Xilinx Artix-7 xc7a100tcsg324-1, Vivado 2026.1:

| Resource | SHA2-256 | SHA2-512 | Device |
|:--|--:|--:|--:|
| LUTs | 3,095 | 7,829 | 63,400 |
| Registers (FFs) | 2,617 | 6,253 | 126,800 |
| Slices | 1,379 | 3,437 | 15,850 |
| Block RAM (36 Kb tiles) | 0 | 1 | 135 |
| DSP48E1 | 0 | 0 | 240 |
| Worst setup slack | 0.233 ns | 0.576 ns | – |

### Terasic DE23-Lite

Altera Agilex 3 A3CZ135BB18AE7S, Quartus Prime Pro 26.3:

| Resource | SHA2-256 | SHA2-512 | Device |
|:--|--:|--:|--:|
| ALMs | 2,481 | 8,235 | 45,800 |
| ALUTs | 3,567 | 10,404 | – |
| Registers | 3,082 | 9,073 | – |
| M20K blocks | 0 | 0 | 353 |
| DSP blocks | 0 | 0 | 184 |
| Worst setup slack | 7.007 ns | 2.158 ns | – |

An ALM holds up to two ALUTs and four registers, so ALMs and Xilinx LUTs cannot
be compared directly. Quartus also duplicates registers while routing, its count
is therefore higher than the number of registers in the RTL.

### Reproducing the results

```console
fpga/run.sh vivado                     # Linux or WSL bash, all variants
fpga/run.sh quartus 256                # only SHA2-256
```
```powershell
.\fpga\run.ps1 vivado                  # Windows PowerShell
.\fpga\run.ps1 quartus 256
```

Vivado or Quartus has to be on `PATH`; `VIVADO` and `QUARTUS_SH` override the
commands. On WSL, `run.sh` uses the Windows installation when there is no Linux
one. If PowerShell refuses to run scripts, use
`powershell -ExecutionPolicy Bypass -File fpga\run.ps1 vivado`.

The table is printed at the end and written with the reports to
`build/fpga/<tool>/`, or to `FPGA_BUILD` when it is set. The Windows tools cannot
keep their projects on the WSL share, so for a checkout there they go to
`%LOCALAPPDATA%\sha2\fpga\<tool>\`.

The ports of the core are wider than the packages of the boards. Therefore
`fpga/rtl/top.sv` shifts the inputs in and the result out serially; its registers
are not part of the tables. The flow measures the core and has no pin
assignments, it does not write a bitstream.

## License

See [LICENSE](LICENSE).
