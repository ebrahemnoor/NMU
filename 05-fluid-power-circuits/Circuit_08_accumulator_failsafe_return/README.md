# Circuit 08 — Accumulator as an emergency power source (fail-safe return)

**Domain:** Hydraulics  
**Level:** Intermediate  
**Standard:** ISO 1219 symbols  
**Source:** Adapted from Esposito, Fig. 9-42  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 08](circuit08_accumulator_failsafe_return.png)

## Objective
Retract a cylinder automatically to a safe position after a power failure.

## Sequence
`Solenoid on → extend  ·  power off → accumulator retracts 1A`

## Key concepts
- Fail-safe design
- Differential cylinder areas
- Accumulator isolation by check valve

## How it works
1. Normal running: solenoid 1V1 energised, P→A. Oil reaches the cap side of 1A and, through check valve 1V2, charges accumulator 1Z1 and the rod side.
2. With pressure on both sides, the larger cap area wins and the cylinder extends.
3. Power or pump failure: the spring returns 1V1, so the cap side vents to tank (A→T).
4. Check valve 1V2 traps the accumulator oil, which now pushes on the rod side and retracts the cylinder to its safe position.
5. Relief valve 1V3 protects the accumulator line from over-pressure.

## Components
| Tag | Component |
|---|---|
| 0P1 | Pump + electric motor |
| 0V1 | System relief valve |
| 1V1 | 3/2 solenoid valve, spring return |
| 1V2 | Check valve |
| 1Z1 | Gas-charged accumulator |
| 1V3 | Accumulator relief valve |
| 1A | Double-acting cylinder |

## Design notes
- The rod side is always pressurised; the cap side wins by area while 1V1 is energised.

## Test checklist
- [ ] Energised: extends.
- [ ] De-energised: retracts using accumulator oil.

## Files
- `circuit08_accumulator_failsafe_return.png` — schematic (high resolution)
- `circuit08_accumulator_failsafe_return.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
