# Circuit 07 — Accumulator as an emergency energy source

**Domain:** Hydraulics  
**Level:** Intermediate  
**Standard:** ISO 1219 symbols  
**Source:** Adapted from textbook figure 'Emergency Sources of Energy'  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 07](circuit07_accumulator_emergency_energy.png)

## Objective
Store energy in an accumulator so the actuator can finish its stroke if the pump fails.

## Sequence
`Pump on → accumulator charges  ·  pump fails → accumulator supplies 1V1`

## Key concepts
- Accumulator charging and discharge
- Pump isolation check valve
- Safety dump valve

## How it works
1. Pump 0P1 feeds the system through check valve 0V2; relief valve 0V1 limits pressure and gauge shows it.
2. Accumulator 0Z2 charges through needle (shut-off) valve 0V3, slowly and in a controlled way.
3. If the pump or the power fails, check valve 0V2 stops the oil running back through the pump, and check valve 0V4 lets the accumulator discharge freely into the system.
4. The stored oil then finishes or reverses the cylinder stroke through 1V1, so the machine can reach a safe position.
5. Before maintenance, dump valve 0V5 is opened to drain the accumulator to tank.

## Components
| Tag | Component |
|---|---|
| 0P1 | Pump + electric motor |
| 0V1 | Pressure-relief valve |
| 0V2 | Check valve (pump protection) |
| 0V3 | Shut-off / needle valve (charging) |
| 0V4 | Check valve (discharge) |
| 0Z2 | Accumulator + gauge |
| 0V5 | Dump valve to tank |
| 1V1 | 4/3 solenoid valve, closed centre |
| 1A | Double-acting cylinder |

## Design notes
- Always fit a dump valve and gauge on an accumulator; it stays pressurised after the pump stops.

## Test checklist
- [ ] Accumulator charges with pump running.
- [ ] Pump stopped: cylinder still completes a stroke.
- [ ] Dump valve drains accumulator.

## Files
- `circuit07_accumulator_emergency_energy.png` — schematic (high resolution)
- `circuit07_accumulator_emergency_energy.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
