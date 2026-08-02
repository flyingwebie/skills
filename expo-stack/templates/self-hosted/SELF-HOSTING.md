# Self-hosting Convex for this app

The app code is identical whether Convex runs in the cloud or here. Only the env wiring and the CLI's target change.

## Origins and ports

| Port | Serves | App env var |
|---|---|---|
| 3210 | Convex API | `EXPO_PUBLIC_CONVEX_URL` — must equal the backend's `CONVEX_CLOUD_ORIGIN` |
| 3211 | HTTP actions (where Better Auth's routes are mounted) | `EXPO_PUBLIC_CONVEX_SITE_URL` — must equal the backend's `CONVEX_SITE_ORIGIN` |
| 6791 | Dashboard | authenticated with the admin key |

Getting these two the wrong way round is the single most common failure. The symptom is misleading: queries work and sign-in 404s, or auth works and no data arrives. Check it first, every time.

## Bring it up

```bash
docker compose up -d

# Generate an admin key. It also authenticates the dashboard, so treat it as a
# secret and use a distinct one per environment.
docker compose exec backend ./generate_admin_key.sh
```

Then in the app's `.env.local`:

```bash
CONVEX_SELF_HOSTED_URL=http://127.0.0.1:3210
CONVEX_SELF_HOSTED_ADMIN_KEY=<the key you just generated>
EXPO_PUBLIC_CONVEX_URL=http://127.0.0.1:3210
EXPO_PUBLIC_CONVEX_SITE_URL=http://127.0.0.1:3211
```

```bash
npx convex dev                                                  # pushes functions, generates types
npx convex env set BETTER_AUTH_SECRET="$(openssl rand -base64 32)"
```

`convex dev`, `convex deploy` and `convex env set` behave exactly as they do against the cloud once those vars are set.

**Do not also set `CONVEX_DEPLOYMENT` or `CONVEX_DEPLOY_KEY`.** Convex refuses to run with a mix of cloud and self-hosted vars, specifically so you cannot deploy to the wrong place. If you hit that error, you have leftovers from a cloud setup.

## Coolify

The compose file is written for Coolify's magic variables — `SERVICE_URL_BACKEND_3210`, `SERVICE_URL_SITE_3211`, `SERVICE_URL_DASHBOARD_6791`, `SERVICE_HEX_64_SECRET`, `SERVICE_USER_POSTGRES`/`SERVICE_PASSWORD_POSTGRES`, `SERVICE_USER_RUSTFS`/`SERVICE_PASSWORD_RUSTFS` — which Coolify generates on first deploy. On plain Docker Compose, set them in a `.env` file next to the compose file.

Once deployed, take the generated API and site FQDNs and put them in the app's env as `EXPO_PUBLIC_CONVEX_URL` and `EXPO_PUBLIC_CONVEX_SITE_URL`.

Expose the RustFS API and console publicly only if you actually need them from outside the stack; the backend reaches RustFS over the internal network.

## Upgrading

Order matters:

1. Read the backend release notes for required SQL migrations. Run them against Postgres **first**.
2. Bump `convex-backend` and `convex-dashboard` **to the same digest, together**. They are versioned as a pair; a floating tag drifts them apart and the failures are confusing.
3. Take a backup before step 1, not after.

## Gotchas that bite later

- **`POSTGRES_URL` carries no database name.** Convex derives the database from `INSTANCE_NAME` with dashes converted to underscores. If the pre-created `POSTGRES_DB` does not match that transform, Convex quietly creates a second, empty database — the app connects fine and your data appears to have vanished. Change `INSTANCE_NAME` and you must change `CONVEX_DB_NAME` to match.
- **`DO_NOT_REQUIRE_SSL=true` is only correct on an internal Docker network.** Moving to a managed or remote Postgres means removing it.
- **Keep Postgres next to the backend.** Cross-region DB latency dominates every query and nothing in the app can compensate.
- **The backend is single-node.** Scale vertically; distributing it means changing the Rust codebase.
- **Back up off-site.** The backups sidecar needs its own admin key and an external S3/R2 target. Backing up into the same RustFS instance protects against nothing.
- **Export archives accumulate.** Every backup run leaves files in `/convex/data/storage/exports`; the `export-cleanup` service sweeps them daily. Without it the volume grows until it fills.
- **Five buckets are required**: `convex-snapshot-exports`, `convex-snapshot-imports`, `convex-modules`, `convex-user-files`, `convex-search-indexes`. The `rustfs-init` job creates them; if you switch storage backends, create them yourself.
- `DISABLE_BEACON=true` opts out of telemetry.

Self-hosted covers the cloud product's free-tier feature set. The hosted product is what is optimised for scale.

## Better Auth specifics

- `trustedOrigins` in `convex/auth.ts` must contain your app scheme (`myapp://`).
- Social redirect URIs use the **site** origin: `<site-origin>/api/auth/callback/<provider>`. Register those exact URLs with each provider — they change when you move environments.
- Verify the routes are live: `curl <site-origin>/api/auth/session` should answer, not 404. If it 404s, `convex/http.ts` is missing or was never pushed.
