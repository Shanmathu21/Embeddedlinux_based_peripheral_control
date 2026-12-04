# Embedded Linux-Based Peripheral Control on Zynq UltraScale+

**Platform:** Xilinx Zynq UltraScale+ MPSoC (AXU2CG) | **OS:** PetaLinux 2020.1 | **Tools:** Vivado, XSCT

A custom PetaLinux system booted **entirely from RAM over JTAG** (no SD card / QSPI), controlling FPGA-side (PL) LEDs and push-buttons from Linux user space through `sysfs`.

---

## 📁 Repository Structure

```
.
├── hardware/
│   ├── design_1.tcl              # Block design recreation script (Vivado IP Integrator)
│   ├── constraints/
│   │   └── led.xdc               # Pin constraints: LED (W13), Key (AA13), LVCMOS33
│   ├── prebuilt/
│   │   ├── design_1_wrapper.xsa  # Hardware export used by PetaLinux
│   │   └── design_1_wrapper.bit  # Bitstream
│   └── vivado_project/           # Original Vivado project (build output git-ignored)
├── software/
│   ├── xsct/
│   │   └── jtag_boot.tcl         # XSCT script: loads bitstream, PMUFW, FSBL, U-Boot, ATF
│   └── linux/
│       ├── key_led_control.sh    # Mirror push-button (gpio510) onto LED (gpio511)
│       └── led_blink.sh          # Blink LED on gpio511
├── docs/
│   └── images/                   # Block design, boot log, test photos
└── README.md
```

---

## 📖 Project Overview

The goal was to bypass the traditional SD-card boot flow and set up a fast JTAG-based development cycle. The system needed:

* A custom hardware platform with AXI GPIO interfaces.
* A minimal PetaLinux 2020.1 distribution configured for **INITRAMFS** booting.
* A scripted boot sequence using the Xilinx Software Command-line Tool (XSCT).
* User-space software to control on-board LEDs and read physical keys.

---

## 🛠️ System Architecture

### 1. Hardware Design (Vivado)
The Processing System (PS) connects to the Programmable Logic (PL) through an AXI interconnect.

* **Processor:** Zynq UltraScale+ MPSoC (Cortex-A53), with DDR4 and UART configured
* **AXI GPIO 0:** Output → board LED (`W13`)
* **AXI GPIO 1:** Input ← board key (`AA13`)
* **UART:** Serial console access

![Vivado Block Design](docs/images/Block_Design.png)
*Figure 1: Vivado IP Integrator block design.*

### 2. Software Stack (PetaLinux)
PetaLinux 2020.1 (Yocto-based), with the root filesystem configured as **INITRAMFS** so the whole OS (`image.ub`) can be loaded into DDR over JTAG.

Build outputs:

| File | Purpose |
|------|---------|
| `system.bit` | FPGA bitstream |
| `pmufw.elf` | Platform Management Unit firmware |
| `zynqmp_fsbl.elf` | First Stage Boot Loader |
| `bl31.elf` | ARM Trusted Firmware (EL3 secure monitor) |
| `u-boot.elf` | Second-stage bootloader |
| `system.dtb` | Device tree |
| `image.ub` | FIT image: Linux kernel + INITRAMFS |

![Generated Build Files](docs/images/Generated_Files.jpeg)
*Figure 2: PetaLinux output directory containing the boot files.*

---

## 🚀 Getting Started

### 1. Recreate the hardware (optional)
```tcl
# In the Vivado Tcl console, inside a new project for the AXU2CG part:
source hardware/design_1.tcl
add_files -fileset constrs_1 hardware/constraints/led.xdc
```
Or use the pre-built `hardware/prebuilt/design_1_wrapper.xsa` directly.

### 2. Build PetaLinux
```bash
petalinux-create -t project --template zynqMP -n plnx
cd plnx
petalinux-config --get-hw-description=<path-to>/hardware/prebuilt/
# Image Packaging Configuration -> Root filesystem type -> INITRAMFS
petalinux-build
petalinux-package --boot --fsbl images/linux/zynqmp_fsbl.elf --u-boot --fpga images/linux/system.bit --force
```

### 3. Boot over JTAG (XSCT)
Edit the `cd` path at the top of [software/xsct/jtag_boot.tcl](software/xsct/jtag_boot.tcl) to point at your `images/linux` directory, then in XSCT:
```tcl
source software/xsct/jtag_boot.tcl
```
Load order: **bitstream → PMU firmware → `psu_init` → FSBL → device tree → U-Boot → ATF**.

When U-Boot starts, stop autoboot in the serial terminal (PuTTY), load the kernel from XSCT, then boot it:
```tcl
# XSCT
targets -set -nocase -filter {name =~ "*A53 #0*"}
dow -data "image.ub" 0x10000000
```
```
# U-Boot (serial console)
bootm 0x10000000
```

![XSCT Command Sequence](docs/images/XSCT_commands.jpeg)
*Figure 3: XSCT console.*

![PuTTY Boot Log](docs/images/Booting.jpeg)
*Figure 4: U-Boot unpacking the FIT image and booting the Linux kernel.*

### 4. Control the peripherals
Log in as `root`, copy the scripts to the board, and run:
```sh
sh key_led_control.sh   # LED follows the push-button
sh led_blink.sh         # LED blinks at 1 Hz
```

| Linux GPIO | Direction | Peripheral |
|-----------|-----------|------------|
| `gpio511` | out | LED (active-low) |
| `gpio510` | in  | Push-button |

---

## 🧪 Results

* **Boot:** The kernel reaches the `petalinux login:` prompt over JTAG in under 20 seconds.
* **Output control:** A shell script toggles the hardware LED automatically.
* **Input processing:** The state of the physical push-button is read and mirrored to the LED, showing two-way hardware-software communication.

![Hardware Testing](docs/images/Testing.jpeg)
*Figure 5: Physical validation on the board.*

---

## 📝 Conclusion

This project connects FPGA logic design with a full operating system, giving a repeatable JTAG workflow for fast embedded software development on the Zynq UltraScale+ platform.
