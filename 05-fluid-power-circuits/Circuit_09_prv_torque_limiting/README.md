# Circuit 09 — Pressure-reducing valve limiting actuator torque

**Domain:** Hydraulics  
**Level:** Intermediate  
**Standard:** ISO 1219 symbols  
**Source:** Adapted from textbook Fig. 3.25  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 09](circuit09_prv_torque_limiting.png)

## Objective
Limit the torque of one rotary actuator while the rest of the system keeps full pressure.

## Sequence
`Solenoid A → reduced-pressure rotation  ·  B → free return`

## Key concepts
- Pressure-reducing valve
- Torque = pressure × displacement
- Bypass check for reverse flow

## How it works
1. Pump 0P1 supplies oil; relief valve 0V1 sets the maximum system pressure.
2. Solenoid A of 1V1: oil flows to the rotary actuator through pressure-reducing valve 1V2.
3. 1V2 holds its outlet pressure at its setting, below system pressure. Torque = pressure × displacement, so the actuator torque is limited while the rest of the machine can still use full pressure.
4. On the return stroke, oil bypasses 1V2 through its check valve.
5. Centre position (tandem): the actuator is held and the pump unloads.

## Components
| Tag | Component |
|---|---|
| 0P1 | Pump + electric motor |
| 0V1 | System relief valve |
| 1V1 | 4/3 solenoid valve, tandem centre |
| 1V2 | Pressure-reducing valve + bypass check |
| 1A | Rotary actuator (limited rotation) |

## Design notes
- Torque limit T = Δp · V / (2π) for a rotary actuator of displacement V per revolution.

## Test checklist
- [ ] Actuator torque capped at PRV setting.
- [ ] Return flow bypasses PRV.

## Files
- `circuit09_prv_torque_limiting.png` — schematic (high resolution)
- `circuit09_prv_torque_limiting.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
