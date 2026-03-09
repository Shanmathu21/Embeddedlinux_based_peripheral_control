# Embedded Linux-Based Peripheral Control on Zynq UltraScale+

 **Platform:** Xilinx Zynq UltraScale+ (AXU2CG) | **OS:** PetaLinux 2020.1

## 📖 Project Overview

This project establishes a rapid development workflow for deploying **Embedded Linux** onto the Xilinx Zynq UltraScale+ MPSoC platform. Unlike traditional methods that rely on SD cards or QSPI flash, this system boots a custom Linux OS **entirely from RAM via JTAG**.

Once booted, the system demonstrates **Hardware-Software Co-Design** by controlling FPGA-side peripherals (LEDs and Push-buttons).

### 🎯 Key Objectives
* **JTAG Boot Workflow:** Use XSCT (Xilinx Software Command-line Tool) to load bitstreams and kernel images.
* **Peripheral Control:** Control PL (Programmable Logic) GPIOs using Linux shell commands.

---

## 🛠️ System Architecture

### 1. Hardware Design (Vivado)
The hardware platform connects the **Processing System (PS)** to the **Programmable Logic (PL)** via AXI Interconnects.
* **Processor:** Zynq UltraScale+ MPSoC (Cortex-A53).
* **AXI GPIO 0:** Configured as **Output** (Connected to Board LEDs).
* **AXI GPIO 1:** Configured as **Input** (Connected to Board Keys).
* **UART:** Enabled for serial console access.



### 2. Software Stack (PetaLinux)
* **Distribution:** PetaLinux 2020.1 (Yocto-based).

---

## 🚀 Getting Started

### Prerequisites
* **Hardware:** ALINX AXU2CG (or compatible Zynq UltraScale+ board).
* **Software:**
    * Vivado Design Suite 2020.1
    * PetaLinux Tools 2020.1
    * XSCT (Xilinx Software Command-line Tool)
    * PuTTY or TeraTerm (Serial Terminal)

