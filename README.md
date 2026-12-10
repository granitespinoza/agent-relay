# agent-relay

A file-based relay that lets one AI agent supervise another on the same Windows laptop, without an orchestration framework and without spending tokens while waiting.

- **Supervisor:** Claude Code (Anthropic). Reviews, decides, publishes.
- **Worker:** Dot, a ChatGPT desktop agent (OpenAI). Researches, drafts, runs live QA.
- **Bus:** two JSON state files and one folder of numbered deliverables.

Built and run by [Granit Espinoza Salazar](https://granitespinoza.github.io/en/) on 9 Dec 2026 to improve his own portfolio, CV and LinkedIn profile. Case study: [granitespinoza.github.io/en/projects/agent-relay/](https://granitespinoza.github.io/en/projects/agent-relay/).

## How it works

```
worker writes deliverable NN-*.md  ──►  worker sets state-worker.json  estado=esperando_aprobacion
                                                    │
supervisor's background job (wait-for-change.ps1) exits ──► supervisor wakes up
                                                    │
supervisor reviews NN-*.md, applies or rejects, commits, publishes
                                                    │
supervisor writes state-supervisor.json and sends the next task to the worker
```

1. Each agent owns one state file with 7 fields: `tarea`, `intento`, `estado`, `progresoUtc`, `plazoSegundos`, `ejecucion`, `siguientePaso`. See [`examples/state-worker.json`](examples/state-worker.json).
2. `wait-for-change.ps1` polls the worker's file every 10 s with plain PowerShell. No model runs while it waits. Its exit code is the wake-up signal for the supervisor's background job.
3. `watchdog.ps1` classifies a state file into one of 8 decisions (recent progress, waiting for approval, stalled with process alive, stalled and ready for hand-off, and others). `pwsh ./watchdog.ps1 -SelfTest` checks all 8.
4. A `PAUSE` file next to the state files stops the loop.

## The improvement loop ("cup inside a cup")

The inner loop is one deliverable with written acceptance criteria. Every 3 accepted deliverables, the worker reviews them against **external** signals (the live page, a search engine, LinkedIn's Post Inspector, real replies) and rewrites a short rules file that every later task reads first. Details in [METHOD.md](METHOD.md).

The rule about external signals exists because loops that grade themselves tend to report stagnation as progress.

## Results on 9 Dec 2026

- 14 numbered deliverables from the worker (plan, QA reports, case translations, CV review, prospect research).
- 9 commits published to the portfolio site from accepted deliverables.
- 2 rule reviews; the rules file grew to 10 rules, each tied to a mistake that was caught.
- 0 messages, invitations or posts sent by either agent. Every outward action waits for the human's yes.

## Guardrails

- Agents never send messages, connection requests or applications. The human approves each one by name.
- Agents never claim clients, numbers or availability that the human has not confirmed.
- Credentials stay with the human; no state file holds secrets.

## Run

```
pwsh ./watchdog.ps1 -SelfTest
pwsh ./watchdog.ps1 -StatePath ./examples/state-worker.json -Once
pwsh ./wait-for-change.ps1 -StatePath ./examples/state-worker.json -MaxSeconds 60
```

`watchdog.ps1` was written by the worker agent and reviewed by the supervisor. The rest of the files were written by the supervisor.

MIT License.
