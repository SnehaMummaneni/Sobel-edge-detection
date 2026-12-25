# Sobel Edge Detection Accelerator — FPGA (Verilog)

A pipelined hardware implementation of the Sobel edge detection algorithm in Verilog, targeting the **Digilent Nexys A7-100T** (AMD Xilinx Artix-7, `XC7A100TCSG324-1`). The design was tested in Vivado 2024.2 behavioral simulation. It has not been run on physical hardware.

The input image and the edge-detected output are in the `images/` folder.

---

## Overview

The design accepts one 8-bit grayscale pixel per clock cycle in raster-scan order. It applies 3x3 Sobel kernels to find horizontal and vertical gradients, then thresholds the result to produce a binary edge map.

- Input: 640x480, 8-bit grayscale
- Output: binary edge map, 255 where |Gx| + |Gy| > THRESHOLD, otherwise 0
- Throughput: 1 pixel per clock cycle
- Latency: 2-row line buffer fill, plus a 7-stage datapath
- Simulation clock: 50 MHz (20 ns period)

---

## Repository Structure

```
Sobel-edge-detection/
├── rtl/
│   ├── sobel_pipeline.v       # top level: 3x3 window, gradients, threshold
│   ├── line_buffer.v          # two BRAM line buffers
│   ├── sobel_control.v        # row/column counters and output valid
│   └── mac_unit.v             # 3-input multiply-accumulate unit
├── sim/
│   ├── sobel_pipeline_tb.v    # testbench: reads image.hex, writes output.raw
│   └── image.hex              # 640x480 grayscale input, one pixel per line
├── Scripts/
│   ├── convert_raw.py         # converts output.raw to a viewable PNG
│   └── golden_model.py        # software Sobel model, compares with output.raw
├── images/
│   ├── input.jpg
│   ├── sobel_output.png
│   └── golden_software_result.png
└── README.md
```

---

## Architecture

```
pixel_in --> line_buffer --> 3x3 window --> 4x mac_unit --> |Gx| + |Gy| --> threshold --> edge_out
in_valid --> sobel_control --> out_valid
```

### line_buffer
Stores two rows in memories marked `ram_style = "block"`, with synchronous read and write so that Vivado can infer block RAM. Outputs three taps: `row2` (current row), `row1` (one row ago) and `row0` (two rows ago).

### sobel_control
Counts rows and columns, and holds `out_valid` low for the 2-pixel image border.

### mac_unit
Multiplies three pixels by three coefficients, then adds the products, in two pipeline stages. Four instances compute the right and left columns for Gx, and the bottom and top rows for Gy.

### sobel_pipeline
Forms the 3x3 window, subtracts the MAC outputs to get Gx and Gy, takes absolute values, adds them and applies the threshold.

```
Gx:  -1  0  +1      Gy:  -1  -2  -1
     -2  0  +2            0   0   0
     -1  0  +1           +1  +2  +1
```

---

## Simulation Workflow

### Prerequisites

```bash
pip install Pillow opencv-python numpy
```

### Step 1: add the files to Vivado

Add the files in `rtl/` as design sources. Add `sobel_pipeline_tb.v` and `image.hex` from `sim/` as simulation sources.

### Step 2: run the behavioral simulation

In the Vivado Tcl console:

```tcl
launch_simulation
run all
```

The testbench prints `[SIMULATION SUCCESSFUL]` when it finishes. The output is written to:

```
<project>.sim/sim_1/behav/xsim/output.raw
```

### Step 3: convert the output to PNG

Set `RAW_PATH` and `PNG_PATH` in `Scripts/convert_raw.py` to match your project location, then run:

```bash
python Scripts/convert_raw.py
```

The script reads the 636x476 active region, adds the 2-pixel border, saves the PNG and opens it.

### Step 4: compare with the golden model

Copy `image.hex` and `output.raw` into the folder you run this from:

```bash
python Scripts/golden_model.py
```

The script computes Sobel in software, compares it with the RTL output pixel by pixel, and reports the number of mismatches.

---

## Parameters

| Name | Location | Value | Notes |
|---|---|---|---|
| THRESHOLD | `rtl/sobel_pipeline.v` | 70 | Lower values show more edges and more noise. Keep it the same in `golden_model.py`. |
| WIDTH, HEIGHT | `sim/sobel_pipeline_tb.v` | 640, 480 | The RTL is fixed at 640x480, so changing the image size also needs RTL changes. |

---

## Known Limitations

- The output has a 2-pixel black border, where the 3x3 window is not evaluated.
- The image size is fixed at 640x480.
- The design has been simulated only, not tested on a board.

---

## Author

Sneha Mummaneni, Electronics and Communication Engineering
Shri Ramdeobaba College of Engineering and Management (RCOEM), Nagpur

## License

MIT License