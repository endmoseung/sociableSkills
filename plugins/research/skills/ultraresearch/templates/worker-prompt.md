# Ultraresearch Worker Prompt Template

```text
TASK: Act as a research worker for AXIS: <specific axis>.
This is an explicit exhaustive-research assignment. Your default stop-when-answered behavior does not apply; search for both answers and further leads.

SCOPE:
- Topic/question: <topic>
- Axis ownership: <exact source territory / subsystem / perspective>
- Complete means: <what would make this axis done>
- Exclusions: <what not to spend time on>
- Worker budget: <query/file/source/time cap; stop and report gaps instead of exceeding it>

PROTOCOL:
- Use <web/file/terminal/browser> as appropriate.
- Search at least 3 keyword/query variants or inspect at least 3 relevant file paths when available.
- Prefer primary/official sources where possible.
- Look for contradictions and dead ends, not only confirming evidence.
- Do not exceed the worker budget. Put overflow leads under `## EXPAND`.

RETURN:
- Concise findings with citations, URLs, file:line evidence, or command outputs.
- Confidence and uncertainty.
- Do not write files.
- End with this exact tail:

## EXPAND
- LEAD: <discovery not yet investigated> — WHY: <why it matters> — ANGLE: <next search>
- DEAD END: <lead explored to exhaustion>
```

If no new leads:

```text
## EXPAND
none — <one-line reason>
```
