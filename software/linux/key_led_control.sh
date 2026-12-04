#!/bin/sh
# Mirror the PL push-button (gpio510) onto the PL LED (gpio511) via sysfs.
# Run on the board as root after Linux boots.

# 1. Setup both pins
echo 511 > /sys/class/gpio/export
echo out > /sys/class/gpio/gpio511/direction

echo 510 > /sys/class/gpio/export
echo in > /sys/class/gpio/gpio510/direction

# 2. Run the control loop
echo "Press the Key to control the LED "
while true; do
    # Read the Key value
    KEY_VAL=$(cat /sys/class/gpio/gpio510/value)

    # Write that value to the LED
    echo $KEY_VAL > /sys/class/gpio/gpio511/value
    
    # Small delay
    sleep 0.05
done