#!/bin/sh
# Blink the PL LED on gpio511 (active-low) via sysfs.
# Run on the board as root after Linux boots.

[ -d /sys/class/gpio/gpio511 ] || echo 511 > /sys/class/gpio/export
echo out > /sys/class/gpio/gpio511/direction

while true; do
    echo 0 > /sys/class/gpio/gpio511/value   # LED ON
    sleep 0.5
    echo 1 > /sys/class/gpio/gpio511/value   # LED OFF
    sleep 0.5
done
