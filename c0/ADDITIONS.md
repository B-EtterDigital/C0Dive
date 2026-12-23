# What we add on top of DeskDive

| # | Addition | Where | Check |
|---|---|---|---|
| A-01 | Its own settings folder, set by the host with `C0DIVE_HOME`, so C0VIBE never reads or changes a DeskDive the user installed | `src/config/mod.rs`, `src/session.rs` | `tests/c0_home.rs` |
| A-02 | A host contract test: the tools, the guide mode refusal and the stop that C0VIBE depends on | `tests/c0_host_contract.rs` | itself, under Xvfb |
| A-03 | The name C0dive in the windows, the tray and the file details, with DeskDive credited; plain words on the confirmation card | `c0/brand/apply.sh` | the script fails when a string it expects is gone or a new visible one appears |
| A-04 | A named place: a click says what it lands on, the card shows that name, and the host can hold a step for the owner's click | `src/models/motor/mod.rs`, `src/control/gate.rs` | `tests/c0_host_contract.rs` |
