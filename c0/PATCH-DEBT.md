# Patch debt: lines of ours inside upstream files

Only allowed to go down. Each line names the reason and whether it was offered upstream.

Ratchet: 5 added lines in 2 files.

| File | Lines | What | Why | Offered upstream |
|---|---|---|---|---|
| `src/config/mod.rs` | 4 | `default_config_dir` returns `C0DIVE_HOME` when the host sets it | C0VIBE keeps its engine's files apart from a DeskDive the user installed | Not yet (a plain embedding switch, worth offering) |
| `src/session.rs` | 1 (1 replaced) | the remembered display choice goes through `default_config_dir` | Same: it built the path by hand | Not yet |
| `.github/workflows/*.yml` (5 files) | 0 (deleted) | upstream's CI workflows are not carried | GitHub Actions is off for our forks | No (fork identity) |

Two more places build `~/.config/deskdive` by hand: `src/models/routing.rs` (`secret`) and `src/models/brain/history.rs`.
Both run only for the engine's own AI models, which C0VIBE never switches on, so they stay as upstream wrote them.
