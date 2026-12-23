//! C0dive A-02: what C0VIBE relies on. Every pull of upstream must pass this before a version is pinned.
//! Needs an X display: run it under `xvfb-run`.
#![cfg(target_os = "linux")]
use std::{
    io::{BufRead, BufReader, Write},
    process::{Child, ChildStdin, Command, Stdio},
    sync::mpsc::{self, Receiver},
    time::{Duration, Instant},
};

use serde_json::{Value, json};
use tempfile::TempDir;

const REPLY: Duration = Duration::from_secs(20);

struct Engine {
    child: Child,
    stdin: ChildStdin,
    replies: Receiver<Value>,
    next: u64,
    host: TempDir,
    user: TempDir,
}

impl Engine {
    fn start(mode: &str) -> Self {
        assert!(
            std::env::var_os("DISPLAY").is_some(),
            "no display: run this suite under xvfb-run"
        );
        let host = tempfile::tempdir().unwrap();
        let user = tempfile::tempdir().unwrap();
        let config = host.path().join("c0dive.toml");
        std::fs::write(
            &config,
            format!("version = 1\n[routing]\nspeech = \"disabled\"\nbrain = \"disabled\"\n[control]\nexecution_mode = \"{mode}\"\n"),
        )
        .unwrap();
        let mut child = Command::new(env!("CARGO_BIN_EXE_deskdive"))
            .args(["--session", "x11", "mcp", "--config"])
            .arg(&config)
            .env("C0DIVE_HOME", host.path())
            .env("HOME", user.path())
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::inherit())
            .spawn()
            .unwrap();
        let stdin = child.stdin.take().unwrap();
        let stdout = BufReader::new(child.stdout.take().unwrap());
        let (send, replies) = mpsc::channel();
        std::thread::spawn(move || {
            for line in stdout.lines().map_while(Result::ok) {
                let value = serde_json::from_str(&line).expect("stdout carries only JSON lines");
                if send.send(value).is_err() {
                    break;
                }
            }
        });
        let mut engine = Self {
            child,
            stdin,
            replies,
            next: 0,
            host,
            user,
        };
        let hello = engine.call(
            "initialize",
            json!({"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"c0vibe","version":"1"}}),
        );
        assert_eq!(hello["result"]["protocolVersion"], "2025-06-18", "{hello}");
        engine
    }

    fn call(&mut self, method: &str, params: Value) -> Value {
        self.next += 1;
        let request = json!({"jsonrpc":"2.0","id":self.next,"method":method,"params":params});
        writeln!(self.stdin, "{request}").unwrap();
        let reply = self.replies.recv_timeout(REPLY).expect("a reply in time");
        assert_eq!(reply["id"], self.next, "{reply}");
        reply
    }

    fn tool(&mut self, name: &str, arguments: Value) -> Value {
        self.call("tools/call", json!({"name":name,"arguments":arguments}))
    }
}

impl Drop for Engine {
    fn drop(&mut self) {
        let _ = self.child.kill();
        let _ = self.child.wait();
    }
}

fn click() -> Value {
    json!({"action":{"click":{"target":{"point":{"x":0.5,"y":0.5}},"button":"left","count":1}}})
}

#[test]
fn guide_mode_sees_and_points_but_never_presses() {
    let mut engine = Engine::start("guide");
    let listed = engine.call("tools/list", json!({}));
    let mut names: Vec<_> = listed["result"]["tools"]
        .as_array()
        .unwrap()
        .iter()
        .map(|tool| tool["name"].as_str().unwrap().to_owned())
        .collect();
    names.sort();
    assert_eq!(
        names,
        [
            "desktop_act",
            "desktop_observe",
            "overlay_annotate",
            "session_resume",
            "session_status",
            "session_stop"
        ]
    );

    let seen = engine.tool("desktop_observe", json!({"max_size":[640, 480]}));
    let content = seen["result"]["content"].as_array().unwrap();
    assert_eq!(content[1]["mimeType"], "image/jpeg", "{}", content[0]);
    let meta: Value = serde_json::from_str(content[0]["text"].as_str().unwrap()).unwrap();
    for key in [
        "bounds",
        "monitors",
        "active_window",
        "width",
        "height",
        "observation_id",
        "envelope",
    ] {
        assert!(meta.get(key).is_some(), "observe lost {key}: {meta}");
    }

    let refused = engine.tool("desktop_act", click());
    let words = refused.to_string();
    assert!(
        refused["error"].is_object() || refused["result"]["isError"] == true,
        "a click went through in guide mode: {words}"
    );
    assert!(words.contains("Guide"), "{words}");

    let drawn = engine.tool(
        "overlay_annotate",
        json!({"shapes":[{"circle":{"center":{"x":0.5,"y":0.5},"radius_px":40}},{"label":{"at":{"x":0.5,"y":0.4},"text":"1"}}]}),
    );
    assert_eq!(drawn["result"]["isError"], false, "{drawn}");
    let cleared = engine.tool("overlay_annotate", json!({"shapes":[]}));
    assert_eq!(cleared["result"]["isError"], false, "{cleared}");

    let status = engine.tool("session_status", json!({}));
    let state = &status["result"]["structuredContent"]["state"];
    assert!(state == "ready" || state == "running", "{status}");
}

#[test]
fn stop_ends_the_program_and_nothing_lands_in_the_users_own_folder() {
    let mut engine = Engine::start("standard");
    let stopped = engine.tool("session_stop", json!({}));
    assert_eq!(
        stopped["result"]["structuredContent"]["state"], "terminated",
        "{stopped}"
    );
    let deadline = Instant::now() + Duration::from_secs(5);
    while engine.child.try_wait().unwrap().is_none() {
        assert!(Instant::now() < deadline, "the engine outlived its stop");
        std::thread::sleep(Duration::from_millis(20));
    }
    assert!(engine.host.path().join("telemetry").exists());
    assert!(!engine.user.path().join(".config/deskdive").exists());
}
