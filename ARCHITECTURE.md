# Architecture

```mermaid
flowchart LR
  U[Dashboard user] -->|HTTPS| C[Caddy: dashboard domain]
  C -->|127.0.0.1:3000| D[Dashboard container]
  D -->|private Docker network\nhttp://caroline:8642| H[Hermes API container]
  H -->|bind mount| V[/home/sam/caroline-data]
  D -->|TLS| S[Supabase]
  O[Operator] -->|SSH as sam| R[Release / backup tooling]
  R --> V
```

Trust boundaries are: public internet to Caddy; loopback-only Caddy to dashboard; a user-defined bridge with no published listener from dashboard to Hermes; and the server-only filesystem boundary for data, backups, and environment files. The bridge intentionally retains outbound access for model providers and Supabase. Hermes’ API configuration must contain the raw `[no_mcp]` sentinel; because the installed version does not emit that sentinel in its configurable toolset catalog, dashboard chat is unavailable until authenticated capabilities and toolsets responses prove a nonempty catalog with zero enabled entries.

The known runtime foundation is root-container Hermes with a restricted host-port mapping and no Docker socket or privileged mode. The dashboard container is non-root, read-only where compatible, has dropped capabilities, no-new-privileges, bounded resources, and no public Docker port.
