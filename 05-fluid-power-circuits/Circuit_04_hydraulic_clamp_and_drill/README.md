# Circuit 04 — Clamp-and-drill sequence with sequence valves

**Domain:** Hydraulics  
**Level:** Advanced  
**Standard:** ISO 1219 symbols  
**Source:** Original design  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 04](circuit04_hydraulic_clamp_and_drill.png)

## Objective
Clamp a part, drill it, retract the drill, then unclamp, using one directional valve and pressure-sequence valves.

## Sequence
`1A+ → 2A+ → 2A− → 1A−`

## Key concepts
- Sequence valves with bypass checks
- Pressure-dependent sequencing
- Tandem-centre unloading
- External drain on sequence valves

## How it works
1. Solenoid A of 1V1: oil goes to the clamp cap side. The clamp extends at low pressure while sequence valve 1V2 stays closed.
2. When the clamp grips the part, pressure rises to the 1V2 setting (e.g. 40 bar). 1V2 opens and the drill feeds forward.
3. Solenoid B: oil goes to the drill rod side, so the drill retracts first while 1V3 stays closed.
4. At the end of the drill stroke, pressure reaches the 1V3 setting and the clamp releases.
5. The bypass checks let return oil pass freely. Sequence settings must be above the free-motion pressure and below relief 0V1.
6. Centre (tandem): both cylinders held, pump unloads.

## Components
| Tag | Component |
|---|---|
| 0P1 | Pump + motor, suction filter |
| 0V1 | System relief valve |
| 1V1 | 4/3 solenoid valve, tandem centre |
| 1V2 | Sequence valve + check (clamp → drill) |
| 1V3 | Sequence valve + check (drill → unclamp) |
| 1A | Clamp cylinder |
| 2A | Drill-feed cylinder |

## Design notes
- Example settings: relief 120 bar, sequence valves 40 bar. They must sit above free-motion pressure and below the relief setting.
- Pressure sequencing is simple but depends on load; for critical machines add limit switches as a check.

## Test checklist
- [ ] Clamp moves first; drill waits.
- [ ] Drill starts only after clamp pressure builds.
- [ ] On return, drill retracts before unclamp.
- [ ] Centre position holds both cylinders.

## Files
- `circuit04_hydraulic_clamp_and_drill.png` — schematic (high resolution)
- `circuit04_hydraulic_clamp_and_drill.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
