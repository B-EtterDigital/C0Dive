# Patch debt: lines of ours inside upstream files

Only allowed to go down. Each line names the reason and whether it was offered upstream.

Ratchet: 32 added lines in 5 files.

| File | Lines | What | Why | Offered upstream |
|---|---|---|---|---|
| `src/config/mod.rs` | 4 | `default_config_dir` returns `C0DIVE_HOME` when the host sets it | C0VIBE keeps its engine's files apart from a DeskDive the user installed | Not yet (a plain embedding switch, worth offering) |
| `src/session.rs` | 1 (1 replaced) | the remembered display choice goes through `default_config_dir` | Same: it built the path by hand | Not yet |
| `src/models/motor/mod.rs` | 12 (4 replaced) | a target sent as a box may carry `label` and `hold` | A click on a position has no words, so upstream's gate lets a click on "Delete file" through. The host says what the place reads and can ask for the owner's click; it can only make a step stricter | Not yet (worth offering) |
| `src/control/gate.rs` | 14 (3 replaced) | `destructive` is true for a held place; the card and the summary show the place's name instead of its raw box | Same | Not yet |
| `src/control/mod.rs` | 1 (1 replaced) | the confirmation card waits 24 seconds instead of 10 | Time to read the question; no answer still means no | No (our choice) |
| `.github/workflows/*.yml` (5 files) | 0 (deleted) | upstream's CI workflows are not carried | GitHub Actions is off for our forks | No (fork identity) |

Two more places build `~/.config/deskdive` by hand: `src/models/routing.rs` (`secret`) and `src/models/brain/history.rs`.
Both run only for the engine's own AI models, which C0VIBE never switches on, so they stay as upstream wrote them.
