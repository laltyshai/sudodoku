# Roadmap

| Step | Status |
|---|---|
| 1. Project, solver, grader, generator | Done |
| 2. Game logic | Done |
| 3. Database, timer, streak | Done |
| 4. Simple screens: levels, game, results, stats, settings | Done, not yet tried on a phone |
| 5. CSV export and import | Next |
| 6. Freeze levels 1-2000 after trying samples | Planned |
| 7. Android release | Planned |

## Notes for later steps

- **CSV:** one file with results, win days and unfinished games, without undo history. Import checks the whole file, shows a preview, makes a backup, then merges or replaces. It accepts both `,` and `;`, since Excel uses `;` in some languages.
- **Levels:** the order of difficulty cannot change after step 6 without breaking progress.
- **Release:** the Android release must not have internet permission. Only the debug and profile builds have it now, for development.
