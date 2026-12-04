# change directory
# Edit this path to your PetaLinux images/linux directory
cd D:/SD_final/petalinux

# connect to hw server
connect -url tcp:127.0.0.1:3121

# reset PSU
targets -set -nocase -filter {name =~ "*PSU*"}
rst

# load bitstream
targets -set -nocase -filter {name =~ "*PS TAP*"}
fpga "./system.bit"

# enable PMU MicroBlaze
targets -set -nocase -filter {name =~ "*PSU*"}
mask_write 0xFFCA0038 0x1C0 0x1C0

# load PMU Firmware
targets -set -nocase -filter {name =~ "*MicroBlaze PMU*"}
dow "pmufw.elf"
con
# wait pmu to start
after 1000

# disable pmu
targets -set -nocase -filter {name =~ "*PSU*"}
mask_write 0xFFCA0038 0x1C0 0x0

# configure APU
targets -set -nocase -filter {name =~ "*APU*"}
mwr 0xffff0000 0x14000000
mask_write 0xFD1A0104 0x501 0x0

# init PSU
source psu_init.tcl
psu_init

# load FSBL
targets -set -nocase -filter {name =~ "*A53 #0*"}
dow "zynqmp_fsbl.elf"
con
after 4000; stop

# load Device Tree Binaries
targets -set -nocase -filter {name =~ "*A53 #0*"}
dow -data "system.dtb" 0x100000

# load SSBL
targets -set -nocase -filter {name =~ "*A53 #0*"}
dow  "u-boot.elf"

# load ATF
targets -set -nocase -filter {name =~ "*A53 #0*"}
dow  "bl31.elf"

con
### load kernel ###
#### STOP PUTTY WITH CTRL+C. RUN BELOW CODES MANUALLY ######
# targets -set -nocase -filter {name =~ "*A53 #0*"}
# dow -data  "image.ub" 0x10000000

### PUTTY
# bootm 0x10000000