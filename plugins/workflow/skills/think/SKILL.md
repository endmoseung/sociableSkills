---
name: think
description: Activate extended thinking mode using Claude Code's built-in /think behavior. Use when the user asks for deeper reasoning — "think harder", "think deeply", "생각해봐", "깊게 생각해", "/think" — or a complex question deserves a larger thinking budget before answering.
---

# think

Activate Claude Code's built-in extended thinking mode. This increases the thinking token budget significantly, allowing deeper reasoning before responding.

---

## When to Use

- User says "생각해봐", "좀 더 생각해", "고민해봐", "깊게 생각해", "천천히 생각해", "신중하게 생각해"
- User says "think harder", "think deeply", "think carefully", "take your time"
- User asks a complex question and explicitly wants thorough reasoning

---

## Behavior

Treat this invocation exactly like Claude Code's built-in `/think` command:

- Use an **extended thinking token budget** — reason at length before producing a response
- Do not rush to answer; spend thinking tokens on exploring the problem space
- The visible response should reflect the depth of reasoning done internally

This is equivalent to the user having typed `/think` before their message.
