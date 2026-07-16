# ultraresearch

Budget-bounded wave-based deep research protocol for Claude Code.

Instead of one search pass, it decomposes a question into orthogonal axes, picks a risk tier and explicit/default worker budget, spawns parallel research subagents per axis, forces each worker to return `EXPAND` leads, expands only within the recorded cap, verifies contested claims (by execution for code-shaped claims, by a claim ledger for high-risk factual claims), and synthesizes only what can be cited.

- Invoke with `/ultraresearch <question>` or by asking for "deep research" / "딥리서치".
- Optional companion: the `last30days` plugin (public marketplace) as a recent-social-signal layer.
- Session artifacts (plan, expansion log, claim ledger, synthesis) are written to a local `.ultraresearch/<timestamp>/` directory, including the risk tier and worker/wave/depth budget used.

See `SKILL.md` for the full protocol, `templates/` for the worker prompt and session journal formats, and `references/source-attribution.md` for lineage.
