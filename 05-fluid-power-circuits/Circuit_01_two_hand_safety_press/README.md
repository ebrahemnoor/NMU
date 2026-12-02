# Circuit 01 — Two-hand safety press with pressure-sequence return

**Domain:** Pneumatics  
**Level:** Intermediate  
**Standard:** ISO 1219 symbols  
**Source:** Original design  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 01](circuit01_two_hand_safety_press.png)

## Objective
Extend a press cylinder only while the operator presses two buttons at once, and return it automatically when the pressing force reaches a set pressure.

## Sequence
`1S1 · 1S2 → 1A+  ·  p ≥ 4 bar → 1A−`

## Key concepts
- AND logic with a two-pressure valve
- Pressure-dependent switching (sequence valve)
- Memory valve (5/2 double pilot)
- Speed control by meter-out throttles

## How it works
1. Both push buttons 1S1 and 1S2 must be pressed; two-pressure valve 1V1 then signals port 14 of memory valve 1V2.
2. 1V2 switches and the cylinder extends at a speed set by throttle 1V4/1V5 (meter-out).
3. When the tool presses the part, cap-side pressure reaches the 4 bar setting of sequence valve 1V3, which signals port 12.
4. 1V2 switches back and the cylinder retracts. One button alone never starts a stroke.

## Components
| Tag | Component |
|---|---|
| 0Z1 | Compressed-air supply, 6 bar |
| 0Z2 | Service unit (filter, regulator) |
| 1S1, 1S2 | 3/2 push-button valves, NC |
| 1V1 | Two-pressure valve (AND) |
| 1V2 | 5/2 double-pilot valve |
| 1V3 | Pressure sequence valve, 4 bar |
| 1V4, 1V5 | One-way flow control valves |
| 1A | Double-acting cylinder |

## Design notes
- Set 1V3 above the free-stroke pressure and below supply pressure, otherwise the press either never returns or returns before contact.
- Pneumatic two-hand logic in a simulator is a training model, not a certified two-hand control (EN ISO 13851).

## Test checklist
- [ ] One button pressed: no motion.
- [ ] Both buttons: 1A extends.
- [ ] Blocked rod: return occurs at 4 bar.
- [ ] Buttons held at end of stroke: return is blocked until released.

## Files
- `circuit01_two_hand_safety_press.png` — schematic (high resolution)
- `circuit01_two_hand_safety_press.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
