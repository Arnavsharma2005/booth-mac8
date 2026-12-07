# booth-mac8

Signed 8-bit multiply-accumulate (MAC) unit in Verilog, with a radix-4 Booth multiplier and a saturating accumulator. Synthesised to SkyWater 130 nm standard cells.

## Architecture

```
a, b, clear, in_valid
   |
[stage 1: operand registers]
   |
 radix-4 Booth multiplier (4 partial products)
   |
[stage 2: product register]
   |
 21-bit adder, overflow check, clamp  <--- acc
   |
[stage 3: accumulator] ---> acc, sat, out_valid
```

- Accepts one operation per cycle. The result appears on the third clock edge, counting the edge that samples the operands.
- `clear` with `in_valid` starts a new sum.
- On overflow, the 20-bit accumulator clamps to its maximum or minimum and `sat` stays high until the next clear.
- Operand and product registers hold their value when idle, which reduces switching.

## Verification

| Test | What it covers |
|---|---|
| `tb_booth_mult8` | All 65,536 operand pairs |
| `tb_mac8` | 120,106 checks against a behavioural model: random traffic, idle gaps, clears, saturation both ways, reset with a full pipeline |
| Gate-level | `tb_mac8` again on the synthesised netlist (zero-delay) |

## Synthesis result

Yosys, `sky130_fd_sc_hd`, typical corner (25 C, 1.8 V), before layout:

| Cells | Flip-flops | Cell area |
|---|---|---|
| 532 | 58 | 4,836 um^2 |

Place and route has not been run yet, so there is no signed-off frequency or power figure.

## Run it

Needs Icarus Verilog, Yosys, Python 3, curl and make.

```
make sim      # RTL simulation
make synth    # downloads the Sky130 library, writes build/area.rpt
make gls      # gate-level simulation
make gds      # place and route, needs LibreLane and Docker
```

## Files

```
rtl/      booth_mult8.v, mac8.v
tb/       self-checking testbenches
synth/    Yosys scripts, library filter, timing constraints (100 MHz target)
config.json   LibreLane configuration
```

Developed with AI assistance (Claude).
