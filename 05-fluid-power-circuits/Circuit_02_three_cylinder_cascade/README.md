# Circuit 02 — Three-cylinder cascade sequence A+ B+ C+ C− B− A−

**Domain:** Pneumatics  
**Level:** Advanced  
**Standard:** ISO 1219 symbols  
**Source:** Original design  
**Author:** Ibrahim Noor — Mechatronics Engineering, New Mansoura University

![Circuit 02](circuit02_three_cylinder_cascade.png)

## Objective
Run three cylinders in a fixed order with pure pneumatic logic, with no signal overlap at any memory valve.

## Sequence
`START → A+ → B+ → C+ → C− → B− → A−`

## Key concepts
- Cascade (group) method
- Signal-overlap elimination
- Limit valves supplied from group lines
- Group selector as memory

## How it works
1. Rest: all cylinders retracted, selector 0V1 on G2. Limit valve a0 is fed from G2 and supplies the START button.
2. START switches 0V1 to G1. G1 drives VA directly: A+ (first move of group 1).
3. a1 and b1 are fed from G1: a1 gives B+, b1 gives C+.
4. c1 (fed from main air) switches 0V1 to G2 and G1 is vented, so no extend signal is left on any valve.
5. G2 drives VC directly: C−. Then c0 gives B− and b0 gives A−.
6. a0 is reached: the circuit is back at rest and waits for the next START. No two signals ever act on one valve at once.

## Components
| Tag | Component |
|---|---|
| 1A–3A | Double-acting cylinders A, B, C |
| VA–VC | 5/2 double-pilot valves (memory) |
| 0V1 | 5/2 double-pilot group selector |
| a0…c1 | 3/2 roller limit valves, NC (×6) |
| 0S1 | 3/2 push-button START, NC |
| 0Z1 | Service unit + compressed-air supply |

## Design notes
- The sequence splits into two groups: G1 = A+ B+ C+, G2 = C− B− A−. One group selector is enough for two groups.
- Every limit valve is supplied only from the group line in which its signal is needed, so a signal disappears as soon as its group is vented.
- c1 is supplied from main air because it is the group-change signal; a0 is supplied from G2 and gates START.

## Test checklist
- [ ] START ignored while G1 is active.
- [ ] B+ only after a1, C+ only after b1.
- [ ] c1 switches to G2; C− starts at once.
- [ ] B− after c0, A− after b0.
- [ ] System stops at home and waits for START.

## Files
- `circuit02_three_cylinder_cascade.png` — schematic (high resolution)
- `circuit02_three_cylinder_cascade.svg` — schematic (vector, editable)
- `Bill_of_Materials.csv` — component list

## Status
Designed and documented with ISO 1219 symbols. The next step is to build the circuit in Festo FluidSIM and run the simulation; until then it is a design study, not a simulation-verified circuit.
