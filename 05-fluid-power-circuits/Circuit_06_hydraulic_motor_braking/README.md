# Circuit 06 — Hydraulic motor braking system

**Domain:** Hydraulics  
**Level:** Advanced  
**Standard:** ISO 1219 symbols  
**Source:** Adapted from Esposito, Fig. 9-20  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 06](circuit06_hydraulic_motor_braking.png)

## Objective
Stop a hydraulic motor smoothly in both directions without pressure spikes when the valve centres.

## Sequence
`Lever L/R → motor turns  ·  centre → braking via 1V2`

## Key concepts
- Check-valve bridge (rectifier)
- Brake relief valve
- Overrunning inertia loads

## How it works
1. Lever shifted: oil drives motor 1M in either direction; the return oil flows back to tank through 1V1.
2. Lever released: the tandem centre blocks A and B. The load inertia keeps the motor turning, so it acts as a pump and pressure builds in the outlet line.
3. The check-valve bridge routes whichever line has the high pressure to the inlet of brake relief valve 1V2.
4. 1V2 opens at its setting and passes the oil to the low-pressure line, so the motor brakes smoothly instead of stopping with a pressure spike.
5. The same relief valve brakes the motor in both directions. The pump unloads through the tandem centre.

## Components
| Tag | Component |
|---|---|
| 0P1 | Pump + electric motor |
| 0V1 | System relief valve |
| 1V1 | 4/3 lever valve, tandem centre |
| 1V2 | Brake relief valve with 4-check bridge |
| 1M | Bidirectional hydraulic motor |

## Design notes
- The four-check bridge sends whichever motor line is high to the single brake relief valve, so one valve brakes both directions.

## Test checklist
- [ ] Motor runs both ways.
- [ ] Valve centred: motor decelerates, pressure capped by 1V2.

## Files
- `circuit06_hydraulic_motor_braking.png` — schematic (high resolution)
- `circuit06_hydraulic_motor_braking.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
