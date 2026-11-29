#!/usr/bin/env python3
"""Read optional battery metadata from the system power-supply sysfs."""

import glob
import json
import os


def read_value(path):
    try:
        with open(path, encoding="ascii") as source:
            return source.read().strip()
    except OSError:
        return ""


def main():
    batteries = sorted(glob.glob("/sys/class/power_supply/BAT*"))
    for battery in batteries:
        battery_type = read_value(os.path.join(battery, "type"))
        if battery_type and battery_type.lower() != "battery":
            continue

        design_raw = read_value(os.path.join(battery, "energy_full_design"))
        try:
            design_capacity = f"{int(design_raw) / 1_000_000:.1f}" if design_raw else ""
        except ValueError:
            design_capacity = ""
        if not design_capacity:
            charge_raw = read_value(os.path.join(battery, "charge_full_design"))
            voltage_raw = read_value(os.path.join(battery, "voltage_min_design"))
            try:
                if charge_raw and voltage_raw:
                    design_capacity = f"{int(charge_raw) * int(voltage_raw) / 1_000_000_000_000:.1f}"
            except ValueError:
                pass

        print(json.dumps({
            "cycleCount": read_value(os.path.join(battery, "cycle_count")),
            "designCapacity": design_capacity,
        }))
        return

    print(json.dumps({"cycleCount": "", "designCapacity": ""}))


if __name__ == "__main__":
    main()
