# Circuit 03 — Electro-pneumatic sequence A+ B+ B− A− with relay control

**Domain:** Electro-pneumatics  
**Level:** Advanced  
**Standard:** ISO 1219 symbols  
**Source:** Original design  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 03](circuit03_electro_pneumatic_relay_sequence.png)

## Objective
Run a two-cylinder sequence with 24 V relay logic and solenoid valves, with a clean single cycle per START.

## Sequence
`START (at home) → A+ → B+ → B− → A−`

## Key concepts
- Relay self-holding (latching)
- Step memory with relays
- NC interlocks
- Solenoid/spring-return valves

## How it works
1. START is accepted only at home (a0 and b0). K1 latches through its own contact: Y1 on, A+.
2. a1 with K1 latches K2: Y2 on, B+.
3. b1 latches K3. The NC contact of K3 drops K2: Y2 off, the spring returns valve B, B−.
4. With K3 set, b0 opens the last NC path of rung 1, so K1 drops: Y1 off, A−. K3 drops with K1.
5. a0 is reached and the cycle ends; a new START is needed (no automatic repeat).
6. Fixes a common mistake: using 'a1 AND b0' for Y2 drops Y2 as soon as B leaves b0.

## Components
| Tag | Component |
|---|---|
| 1A, 2A | Double-acting cylinders |
| 1V1, 2V1 | 5/2 solenoid valves, spring return (Y1, Y2) |
| a0…b1 | End-position sensors (reed switches) |
| S1 | START push-button, NO |
| K1–K3 | 24 V relays (cycle, B-extend, B-done memory) |
| 0Z1 | Service unit + air supply |

## Design notes
- K1 holds the cycle, K2 holds B extended until b1, K3 remembers that B has finished.
- A common error is Y2 = a1 · b0: b0 opens as soon as B moves, so Y2 drops immediately. The K2 latch avoids this.
- With spring-return valves, a power loss de-energises Y1 and Y2 and both cylinders retract.

## Test checklist
- [ ] START ignored away from home.
- [ ] B+ only after a1.
- [ ] B− at b1 even though a1 is still on.
- [ ] A− only after B is back at b0.
- [ ] No automatic repeat.

## Files
- `circuit03_electro_pneumatic_relay_sequence.png` — schematic (high resolution)
- `circuit03_electro_pneumatic_relay_sequence.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
