# Dashboard

The production dashboard image uses Node 22, a committed-lockfile `npm ci` build, Next standalone output, a non-root final user, health checks, loopback-only host binding, a user-defined bridge with no published listener, log rotation, resource limits, a read-only root filesystem, tmpfs, dropped capabilities, and no-new-privileges. It has no Docker socket or privileged mode. Builds explicitly target `linux/amd64` for the VPS.

Only `dashboard.caroline.itsai.solutions` is in scope. Caddy proxies it to `127.0.0.1:3000`; public auth and webhook domains are deferred. `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, and `NEXT_PUBLIC_APP_URL` are explicit non-secret build inputs and therefore browser-visible. The dashboard server environment is separate. Do not expose a server role key or Hermes API key to client code. The sanitized host-health directory is mounted read-only at `/app/state`.
