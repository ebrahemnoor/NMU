# Circuit 10 — Speed control of a hydraulic motor

**Domain:** Hydraulics  
**Level:** Intermediate  
**Standard:** ISO 1219 symbols  
**Source:** Adapted from Esposito, Fig. 9-19  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 10](circuit10_motor_speed_control.png)

## Objective
Keep motor speed constant under changing load in both directions.

## Sequence
`Lever L/R → motor turns at set speed  ·  centre → hold, pump unloads`

## Key concepts
- Pressure-compensated flow control
- Meter-in speed control
- Tandem centre

## How it works
1. Pump 0P1 delivers oil; relief valve 0V1 limits the system pressure (example setting 100 bar).
2. Flow control 1V2 sits in the pressure line (meter-in). Its compensator keeps the flow constant, so motor speed stays the same when the load changes.
3. Lever to the left: P→A and B→T, the motor turns one way. Lever to the right: P→B and A→T, the motor reverses.
4. Centre (tandem): A and B are blocked and P→T, so the pump unloads to tank at low pressure while the motor is held.
5. The flow-control knob sets the motor speed in both directions.

## Components
| Tag | Component |
|---|---|
| 0P1 | Fixed-displacement pump + electric motor |
| 0Z1 | Suction filter |
| 0V1 | Pressure-relief valve |
| 1V2 | Pressure-compensated flow control + check |
| 1V1 | 4/3 directional valve, lever, spring-centred |
| 1M | Bidirectional hydraulic motor |

## Design notes
- Motor speed n = Q / V; the compensator keeps Q constant when load pressure changes.

## Test checklist
- [ ] Speed stays constant when load changes.
- [ ] Same set speed in both directions.

## Files
- `circuit10_motor_speed_control.png` — schematic (high resolution)
- `circuit10_motor_speed_control.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
