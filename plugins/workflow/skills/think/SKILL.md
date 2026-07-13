---
name: think
description: Use a deliberate-reasoning response protocol when the user asks for deeper reasoning — "think harder", "think deeply", "생각해봐", "깊게 생각해", "/think" — or a complex question deserves a slower evidence-first answer. This skill does not control hidden model token budgets or invoke a client built-in.
---

# Think

Use a deliberate-reasoning response protocol. This skill changes how the agent works through the request: slow down, gather evidence before conclusions, state assumptions, and produce a more careful answer.

It does **not** control hidden model token budgets, guarantee extra internal reasoning, or invoke a client built-in command. If the surrounding client has its own `/think` feature, the user can invoke that directly; this skill is the repo-local workflow contract.

---

## When to Use

- User says "생각해봐", "좀 더 생각해", "고민해봐", "깊게 생각해", "천천히 생각해", "신중하게 생각해"
- User says "think harder", "think deeply", "think carefully", "take your time"
- User asks a complex question and explicitly wants thorough reasoning

---

## Behavior

When this skill is active:

- Identify the decision, ambiguity, or risk before answering.
- Retrieve or inspect evidence when the answer depends on files, tools, or current state.
- Separate confirmed facts from assumptions.
- Explain the reasoning path enough for the user to audit it, without dumping private chain-of-thought.
- Ask a narrow question only when a missing decision would materially change the answer.

Do not claim that this skill "increased the thinking budget" or that it is equivalent to a native `/think` command.
