# Levels

## Status

The app currently uses 40 draft levels from `assets/draft_levels.txt`, written by `dart run tool/generate_draft_levels.dart`. They are for trying things out and may change.

The real level files and the command that writes them are planned for step 6 of the [roadmap](roadmap.md), so parts marked *planned* below do not exist yet.

In development builds, **Settings > Unlock all levels** opens every level, so that each difficulty can be tried.

## File format

One level per line: number, difficulty, the 81 clues (`0` for empty) and the 81 solution digits, separated by spaces.

## Why levels ship as files (planned)

Levels 1-2000 will be generated once and shipped in `assets/levels/`. The app will not create them from seeds: any later change to the generator would then silently change old levels and break saved progress.

- New levels go in a new file, after the last existing number.
- The command refuses to change existing files.
- A checksum test fails if a published file changes.

**Never edit, reorder or regenerate a published level file.**

## Difficulty

A puzzle is graded by the hardest technique needed to solve it, not by its number of clues.

| Difficulty | Techniques added | Planned levels |
|---|---|---|
| Easy | Naked and hidden singles | 1-200 |
| Medium | Locked candidates, naked and hidden pairs | 201-700 |
| Hard | Naked and hidden triples, X-Wing | 701-1400 |
| Expert | XY-Wing, Swordfish | 1401-2000 |

## How a puzzle is made

1. Fill a grid at random, always the same way for the same seed.
2. Remove clues in symmetric pairs, as long as the allowed techniques can still solve it.
3. Keep the puzzle only if it needs exactly the requested difficulty; otherwise try again.

Easy puzzles keep at least 34 clues.

A puzzle the grader can solve has exactly one solution and never needs a guess. The tests confirm this with a separate brute-force solver.

`StableRandom` is used instead of Dart's own random numbers, which may change between Dart versions.
