# Embedded Linux-Based Peripheral Control on Zynq UltraScale+

**Platform:** Xilinx Zynq UltraScale+ (AXU2CG) | **OS:** PetaLinux 2020.1

---

## 📖 Project Overview

This project establishes a rapid development workflow for deploying **Embedded Linux** onto the Xilinx Zynq UltraScale+ MPSoC platform. Unlike traditional methods that rely on SD cards or QSPI flash, this system boots a custom Linux OS **entirely from RAM via JTAG**.

Once booted, the system demonstrates **Hardware-Software Co-Design** by controlling FPGA-side peripherals (LEDs and Push-buttons) directly from the Linux user space.

### 🎯 Key Objectives
* **JTAG Boot Workflow:** Use XSCT (Xilinx Software Command-line Tool) to load bitstreams and kernel images directly into memory.
* **Peripheral Control:** Control PL (Programmable Logic) GPIOs using Linux shell commands.

---

## 🛠️ System Architecture

### 1. Hardware Design (Vivado)
The hardware platform connects the **Processing System (PS)** to the **Programmable Logic (PL)** via AXI Interconnects. 
* **Processor:** Zynq UltraScale+ MPSoC (Cortex-A53)
* **AXI GPIO 0:** Configured as **Output** (Connected to Board LEDs)
* **AXI GPIO 1:** Configured as **Input** (Connected to Board Keys)
* **UART:** Enabled for serial console access

![Vivado Block Design](Docs/Block_Design.png)
*Figure 1: Vivado IP Integrator Block Design.*

### 2. Software Stack (PetaLinux)
* **Distribution:** PetaLinux 2020.1 (Yocto-based)
* **Output Files Generated:** The build process generates the following critical components:
    * **First Stage Bootloader (FSBL):** `zynqmp_fsbl.elf`
    * **Platform Management Unit (PMU) Firmware:** `pmufw.elf`
    * **U-Boot:** `u-boot.elf`
    * **Linux Kernel / RootFS:** `image.ub`

![Generated Build Files](Docs/Generated_Files.jpeg)
*    Figure 2: PetaLinux output directory containing the required boot files.

---

## 🚀 Execution & Deployment

### 1. JTAG Boot Process (XSCT)
Using the Xilinx Software Command-line Tool (XSCT), we establish a connection to the hardware target, initialize the processor, and download our generated hardware and software components directly into memory.

![XSCT Command Sequence](Docs/XSCT_commands.jpeg)
*Figure 3: XSCT Console.*

### 2. Linux Boot Sequence
After successfully loading the bitstream, bootloaders, and kernel images via XSCT, the processor is released to boot. U-Boot takes over, verifies the FIT image, and hands off control to the Linux kernel.

![PuTTY Boot Log](Docs/Booting.jpeg)
*Figure 4: PuTTY serial console showing U-Boot unpacking the FIT image and the Linux kernel.*

---

## 🧪 Testing & Validation

The hardware-software co-design is validated by interacting with the physical board through the `sysfs` interface (`/sys/class/gpio`). 

By mapping the AXI GPIO base addresses to Linux user space, we can monitor button presses (inputs) and toggle LEDs (outputs) in real-time.

![Hardware Testing](Docs/Testing.jpeg)
*Figure 5: Physical validation on the board.*
