# Caroline

Caroline is an internal legal-operations dashboard and a constrained assistant runtime. It is not a legal-advice system. The dashboard and runtime are deployed separately, communicate only over a private Docker network, and chat remains disabled unless the runtime’s authenticated capability check proves the zero-tool policy.

Start with [deployment documentation](docs/deployment.md), then follow the [operations runbook](docs/operations-runbook.md). No production system is changed by this repository alone.
