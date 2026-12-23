//! C0dive A-01: the host's folder wins, and an empty value means "not set".
//! One test, one process: the environment is shared by every test in a binary.
use std::path::PathBuf;

#[test]
fn the_host_folder_holds_every_engine_file() {
    // SAFETY: this binary runs no other test and starts no thread before these calls.
    unsafe { std::env::set_var("C0DIVE_HOME", "/tmp/c0dive-home") };
    let root = PathBuf::from("/tmp/c0dive-home");
    assert_eq!(
        deskdive::config::default_config_dir(),
        Some(root.clone())
    );
    assert_eq!(
        deskdive::session::remembered_path(),
        Some(root.join("session"))
    );

    // SAFETY: as above.
    unsafe { std::env::set_var("C0DIVE_HOME", "") };
    let fallback = deskdive::config::default_config_dir().unwrap();
    assert!(fallback.ends_with(".config/deskdive"), "{fallback:?}");
}
