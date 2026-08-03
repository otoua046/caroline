# Caroline chat

Caroline is an internal legal-operations assistant, not a lawyer. She labels verified facts, source-derived statements, inferences, operational recommendations, and legal judgments; legal judgments go to a lawyer. The source-controlled identity and six foundational skills are generic and auditable.

Chat is disabled until deployment proves the exact config with `hermes config check`, authenticates `/v1/capabilities`, and authenticates `/v1/toolsets`. The latter must show `no_mcp` as the only enabled toolset and zero resolved enabled tools; `/health/detailed` is the authenticated readiness check. There must be no terminal, files, code, delegation, cron, memory, session-search, skills, MCP, or external integration tools available. Missing context is a request for the minimum needed information, not a reason to infer client facts.
