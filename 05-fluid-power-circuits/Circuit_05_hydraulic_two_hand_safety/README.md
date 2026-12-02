# Circuit 05 — Hydraulic two-hand safety circuit

**Domain:** Hydraulics  
**Level:** Advanced  
**Standard:** ISO 1219 symbols  
**Source:** Adapted from Esposito, Fluid Power with Applications, Fig. 9-18  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 05](circuit05_hydraulic_two_hand_safety.png)

## Objective
Extend a hydraulic cylinder only while both pilot buttons are held, and retract it at once when either is released.

## Sequence
`1S1 · 1S2 → 1A+  ·  ¬1S1 ∨ ¬1S2 → 1A−`

## Key concepts
- Series AND with pilot valves
- Shuttle (OR) valve
- Pilot-operated 4/3 valve
- Tandem-centre unloading

## How it works
1. Pilot oil passes through push-button valves 1S1 and 1S2 in series. Only when both are pressed does it reach the extend pilot of 1V1, so 1A extends (AND).
2. If either button is released, its B port sends pilot oil through shuttle valve 1V2 to the retract pilot, and 1A returns at once (OR).
3. With no pilot signal, the springs centre 1V1; A and B are blocked and the pump unloads through the tandem centre.
4. Both of the operator's hands must stay on the buttons for the whole stroke, keeping them away from the moving tool.

## Components
| Tag | Component |
|---|---|
| 0P1 | Pump + electric motor |
| 0V1 | Pressure-relief valve |
| 1S1/1S2 | 4/2 push-button pilot valves |
| 1V2 | Shuttle valve (OR) |
| 1V1 | 4/3 pilot-operated valve, tandem centre |
| 1A | Double-acting cylinder |

## Design notes
- The extend pilot passes through both buttons in series; either released button sends a retract signal through the shuttle.

## Test checklist
- [ ] One button: no extension.
- [ ] Both buttons: extension.
- [ ] Release either: immediate retraction.

## Files
- `circuit05_hydraulic_two_hand_safety.png` — schematic (high resolution)
- `circuit05_hydraulic_two_hand_safety.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
