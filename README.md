# Embedded Linux-Based Peripheral Control on Zynq UltraScale+

**Board:** ALINX AXU2CG (Zynq UltraScale+ XCZU2CG) | **OS:** PetaLinux 2020.1 | **Tools:** Vivado, XSCT, PuTTY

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
│   └── images/                   # Block design, build output, XSCT, boot log, test photo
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

![Vivado Block Design](docs/images/Block_Design.png)
*Figure 1: Vivado IP Integrator block design.*

| Block | Instance | Role |
|-------|----------|------|
| Zynq UltraScale+ MPSoC | `zynq_ultra_ps_e_0` | Cortex-A53 PS. Drives the PL through the **M_AXI_HPM0_LPD** master port and supplies the PL clock (`pl_clk0`) and reset (`pl_resetn0`). `SDIO_1` is enabled. |
| AXI Interconnect | `ps8_0_axi_periph` | 1 slave → 2 masters. `M00_AXI` → `axi_gpio_0`, `M01_AXI` → `axi_gpio_1`. |
| Processor System Reset | `rst_ps8_0_99M` | Synchronises `pl_resetn0` to the ~100 MHz `pl_clk0` domain and drives the interconnect/peripheral resets. |
| AXI GPIO (output) | `axi_gpio_0` | 1-bit output → external port **`leds`** (pin `W13`). |
| AXI GPIO (input) | `axi_gpio_1` | 1-bit input ← external port **`keys`** (pin `AA13`). Its interrupt `ip2intc_irpt` is wired to the PS `pl_ps_irq0`. |

All I/O uses `LVCMOS33`, and the bitstream is compressed (`BITSTREAM.GENERAL.COMPRESS TRUE`).

### 2. Software Stack (PetaLinux)
PetaLinux 2020.1 (Yocto-based), with the root filesystem configured as **INITRAMFS** so the whole OS (`image.ub`) can be loaded into DDR over JTAG.

![Generated Build Files](docs/images/Generated_Files.jpeg)
*Figure 2: `images/linux` output directory after `petalinux-build`.*

Files used for the JTAG boot:

| File | Purpose |
|------|---------|
| `system.bit` | FPGA bitstream |
| `pmufw.elf` | Platform Management Unit firmware |
| `zynqmp_fsbl.elf` | First Stage Boot Loader |
| `bl31.elf` | ARM Trusted Firmware (EL3 secure monitor) |
| `u-boot.elf` | Second-stage bootloader |
| `system.dtb` | Device tree |
| `image.ub` | FIT image: gzip-compressed kernel + `petalinux-image-minimal` ramdisk + DTB |

The build also produces `Image`, `vmlinux`, `rootfs.cpio.gz`, `rootfs.tar.gz`, `rootfs.jffs2`, `boot.scr` and QEMU device trees. These are not needed for the JTAG flow.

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
```

### 3. Boot over JTAG (XSCT)
Copy the files from `images/linux` (plus `psu_init.tcl` from the hardware export) into one folder. Edit the `cd` path at the top of [software/xsct/jtag_boot.tcl](software/xsct/jtag_boot.tcl) to point at that folder, then in XSCT:
```tcl
source software/xsct/jtag_boot.tcl
```

![XSCT Command Sequence](docs/images/XSCT_commands.jpeg)
*Figure 3: XSCT console. The script connects to `hw_server` (`tcp:127.0.0.1:3121`), resets the PSU, programs `system.bit` and downloads `pmufw.elf` to the MicroBlaze PMU.*

The script then runs `psu_init` (clocks, DDR, MIO), loads the FSBL to A53 #0, places `system.dtb` at `0x100000`, and loads U-Boot and ATF.

When U-Boot starts, press a key in the serial terminal (PuTTY, 115200 baud) to stop autoboot. Then load the kernel from XSCT and boot it:
```tcl
# XSCT
targets -set -nocase -filter {name =~ "*A53 #0*"}
dow -data "image.ub" 0x10000000
```
```
# U-Boot (serial console)
ZynqMP> bootm 0x10000000
```

![PuTTY Boot Log](docs/images/Booting.jpeg)
*Figure 4: Serial boot log.*

The boot log confirms:
* **FSBL 2020.1** → **ATF BL31 v2.2** running on XCZU2CG at `0xfffea000` → **U-Boot 2020.01**
* `DRAM: 2 GiB`, `PMUFW: v1.1`, `EL Level: EL2`, **`Bootmode: JTAG_MODE`**
* `bootm 0x10000000` loads the FIT image: an AArch64 gzip kernel (7.8 MiB, load/entry `0x00080000`, SHA-256 verified) and the `petalinux-image-minimal` ramdisk

### 4. Control the peripherals
Log in as `root`, copy the scripts to the board, and run:
```sh
sh key_led_control.sh   # LED follows the push-button
sh led_blink.sh         # LED blinks at 1 Hz
```

| Linux GPIO | Direction | Peripheral | Package pin |
|-----------|-----------|------------|-------------|
| `gpio511` | out | PL LED (active-low) | `W13` |
| `gpio510` | in  | PL push-button | `AA13` |

---

## 🧪 Results

![Hardware Testing](docs/images/Testing.jpeg)
*Figure 5: AXU2CG board with the JTAG cable and USB-UART connected. Pressing the PL key lights the PL LED, driven from Linux user space by `key_led_control.sh`.*

* **Boot:** The kernel reaches the `petalinux login:` prompt over JTAG in under 20 seconds.
* **Output control:** `led_blink.sh` toggles the LED automatically.
* **Input processing:** The push-button state is read through `sysfs` and mirrored to the LED, showing two-way hardware-software communication.

---

## 📝 Conclusion

This project connects FPGA logic design with a full operating system, giving a repeatable JTAG workflow for fast embedded software development on the Zynq UltraScale+ platform.
