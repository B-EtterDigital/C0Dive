# C0dive

C0dive is the desktop engine inside [C0VIBE](https://c0vibe.dev): it lets C0re, C0VIBE's agent, see your screen,
point at things, and, when you allow it, click and type for you.

It is a fork of [DeskDive](https://github.com/lymvista/DeskDive) by lymvista and the DeskDive contributors, used under
the MIT option of its `MIT OR Apache-2.0` licence. The engine is theirs. `LICENSE-MIT`, `LICENSE-APACHE`, `NOTICE` and
`THIRD_PARTY_LICENSES/` ship with every build.

| Branch | What it holds |
|---|---|
| `main` | DeskDive exactly as upstream publishes it. Nothing of ours is committed here. |
| `c0/main` | `main` plus our work. C0VIBE's builds come from here. |

| Path | What it is |
|---|---|
| `c0/PATCH-DEBT.md` | Every line of ours inside an upstream file, with its reason. The count may only go down. |
| `c0/ADDITIONS.md` | What we add on top. A pull that loses a row is a failed pull. |
| `c0/brand/apply.sh` | Puts our name into a build tree. It runs on a copy, never on this branch. |
| `c0/build/build.sh` | Builds and packs the engine for one system inside a container. |
| `tests/c0_home.rs`, `tests/c0_host_contract.rs` | What C0VIBE relies on. They must pass before a new version is pinned. |

GitHub Actions is off for this fork, so upstream's workflow files are not carried on `c0/main`.
