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
3. The listener compares file text only; it does not validate state or launch an agent. `watchdog.ps1` is read-only and classifies a state file into one of 8 decisions (recent progress, waiting for approval, stalled with process alive, stalled and ready for hand-off, and others). `pwsh ./watchdog.ps1 -SelfTest` checks all 8.
4. A `PAUSE` file next to the state files stops the loop.

## The improvement loop ("cup inside a cup")

The inner loop is one deliverable with written acceptance criteria. Every 3 accepted deliverables, the worker reviews them against **external** signals (the live page, a search engine, LinkedIn's Post Inspector, real replies) and rewrites a short rules file that every later task reads first. Details in [METHOD.md](METHOD.md).

The rule about external signals exists because loops that grade themselves tend to report stagnation as progress.

## Pilot log, 9 Dec 2026

Activity reported by the pilot, not measured impact: 14 numbered deliverables, 9 portfolio commits from accepted deliverables, 2 rule reviews and 10 rules. The pilot did not measure conversion, autonomous recovery or cost savings.

## Guardrails

In the pilot, Claude Code reviewed portfolio changes and some were published to the site. Outreach remained draft-only: neither agent sent messages, invitations, applications or social posts. That was an operating rule, not an access control enforced by PowerShell.

## Verify locally (PowerShell 7.5+)

From the repository root, run `pwsh ./watchdog.ps1 -SelfTest` for eight state-classification cases, then `pwsh ./watchdog.ps1 -LiveTest` for the timed transition. Run `pwsh ./watchdog.ps1 -StatePath ./examples/state-worker.json -Once` to classify a sample file.

**Test the listener separately.** Use a disposable copy of `examples/`. With `wait-for-change.ps1` running against the copied state file, edit the file and expect exit 0. Run it again without a change and expect exit 1 on timeout. Create a `PAUSE` file next to the copied state before starting it and expect exit 3. These checks do not start a supervisor.

**Start the rules file.** For a fresh pilot, create your own `LECCIONES.md` and seed it with the example rules in `METHOD.md`. The original pilot's private notes are not included.

**Still to demonstrate publicly:** a redacted pilot trace with one attempt ID from worker completion through supervisor review and acknowledgment, plus restart, repeated updates without duplicate delivery, and safe handling of incomplete state files.

`watchdog.ps1` was written by the worker agent and reviewed by the supervisor. The rest of the files were written by the supervisor.

MIT License.
