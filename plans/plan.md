# Plan for Panfolio (Recipe Manager)

## Goals
Build production-quality, offline-first cross-platform recipe manager per spec.

## Steps
1. Architecture proposal (clean arch, modules, DI, Riverpod)
2. Folder structure
3. Database schema (Drift) with migrations/indexes/FTS
4. Phase 0: Scaffolding - create Flutter project with packages
5. Phase 1: Data layer + ingredient parser (core)
6. Phase 2: Web import parser + fixtures/tests
7. Phase 3: Library UI
8. Phase 4: Scaling/conversion
9. Phase 5: Grocery list
10. Phase 6: Meal planner
11. Phase 7: Cooking mode + timers
12. Phase 8: Backup/import-export
13. Phase 9: OCR import
14. Phase 10: Sync + purchase flow
15. CI, docs, tests

## Constraints
- No ads/subs/tracking
- Original design/assets
- Offline-first
- Free 25 recipes, IAP unlock
- Sync behind flag
- OCR pluggable LLM cleanup behind interface (disabled by default)
