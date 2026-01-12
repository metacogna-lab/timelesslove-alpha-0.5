# Timeless Love Contracts

This directory defines the canonical API contracts for the Timeless Love platform. Every backend, frontend, automation script, or external integration must consume these interfaces instead of inventing ad-hoc types. Treat this directory as immutable—changes require an explicit version bump and a migration note.

## Structure

| Path | Purpose |
|------|---------|
| `types/index.ts` | TypeScript interfaces/enums that describe all domain entities shared across services |
| `api/openapi.yaml` | Authoritative OpenAPI 3.0 specification for the HTTP API surface |

## Versioning Rules

1. **Additive first** – introducing new optional fields or new endpoints is a minor version bump. Removing/changing semantics is a major version bump.
2. **Review required** – open a PR that updates this directory and tag both backend and frontend owners. No direct commits.
3. **Generated clients** – consumers should pull from these contracts (e.g., `pnpm dlx openapi-typescript` on `api/openapi.yaml`) instead of copying JSON by hand.

## Usage Tips

- **Backend**: import `contracts/types` as a local package or git submodule so FastAPI/Pydantic schemas stay aligned. Validate outgoing responses against the interfaces before returning to clients.
- **Frontend**: use the same types to power React Query hooks/RTK slices. Generated hooks from OpenAPI will remain in sync when this spec is updated.
- **External partners**: share `api/openapi.yaml` so they can self-generate SDKs in their language of choice.

## Tooling

We use [Bun](https://bun.sh) as the package manager/runtime for contract validation. Install Bun locally (`curl -fsSL https://bun.sh/install | bash`), then run:

```bash
bun install          # install dev dependencies (spectral, typescript)
bun run lint:contracts
bun run check:types
bun run ci           # runs both commands above
```

The GitHub Actions workflow mirrors these commands to keep CI consistent.

## Adding a New Contract

1. Extend `types/index.ts` with the new interface or enum.
2. Mirror the schema inside `api/openapi.yaml` so HTTP clients can rely on it.
3. Document the change in your PR (include migration notes and consumer expectations).
4. Only merge after both backend and frontend code has been updated to honor the new contract.

By centralising all data-shape decisions here, we can safely scale the codebase without breaking downstream clients.
