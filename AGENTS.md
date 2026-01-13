# AGENTS.md - Repository Guidelines

## Build/Lint/Test Commands
- **All tests:** `pytest` (backend), `bun test` (frontend), `npm run ci` (contracts)
- **Single test:** `pytest tests/test_file.py::TestClass::test_method -v`, `bun test specific.test.ts`
- **Lint:** `npm run lint:contracts`, `mypy` (Python)
- **Type check:** `npm run check:types`, `tsc --noEmit`

## Code Style Guidelines
- **Package Manager:** Always use `bun` for JS/TS (never npm/yarn/pnpm)
- **Python:** 3.13+, FastAPI, Pydantic schemas, service layer pattern
- **Naming:** camelCase (JS/TS), snake_case (Python), kebab-case (files)
- **Imports:** Explicit, service layer separation, dependency injection
- **Frontend APIs:** `Bun.serve()` not Express, `bun:sqlite` not better-sqlite3
- **Types:** Pydantic models (backend), TypeScript strict (frontend), OpenAPI contracts
- **Security:** RBAC enforcement, structured logging, never bypass checks
- **Testing:** pytest fixtures, bun test, validate all changes
- **Cursor Rules:** Use Bun for all JS/TS ops, HTML imports support React/CSS</content>
</xai:function_call</xai:function_call name="read">
<parameter name="filePath">AGENTS.md