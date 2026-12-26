# Roadmap

| Step | Status |
|---|---|
| 1. Project, solver, grader, generator | Done |
| 2. Game logic | Done |
| 3. Database, timer, streak | Done |
| 4. Simple screens: levels, game, results, stats, settings | Done, not yet tried on a phone |
| 5. CSV export and import | Done, not yet tried on a phone |
| 6. Freeze levels 1-2000 after trying samples | Next |
| 7. Android release | Planned |

## Notes for later steps

- **Levels:** the order of difficulty cannot change after step 6 without breaking progress. Change `levelSet` in `level_loader.dart` from `draft` to its final name, so that draft exports are refused.
- **Release:** the Android release must not have internet permission. Only the debug and profile builds have it now, for development.
