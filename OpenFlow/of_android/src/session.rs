// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// OpenFlow Android Subsystem - App Session & Display Stream Manager

use anyhow::{bail, Result};
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::sync::Arc;
use tokio::process::{Child, Command};
use tokio::sync::Mutex;
use tracing::{error, info, warn};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum WindowDisplayMode {
    /// Tablet / DeX-style multi-pane landscape layout (1280x800 at 160 DPI)
    Desktop,
    /// Smartphone-style portrait layout (500x1000 at 320 DPI)
    Mobile,
    /// Ultra-wide gaming canvas (1920x1080 at 200 DPI)
    Gaming,
}

impl WindowDisplayMode {
    pub fn resolution_and_dpi(&self) -> (&'static str, u32) {
        match self {
            WindowDisplayMode::Desktop => ("1280x800", 160),
            WindowDisplayMode::Mobile => ("500x1000", 320),
            WindowDisplayMode::Gaming => ("1920x1080", 200),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActiveAppSession {
    pub package_name: String,
    pub label: String,
    pub mode: WindowDisplayMode,
    pub pid: Option<u32>,
    pub window_title: String,
}

pub struct SessionManager {
    sessions: Arc<Mutex<HashMap<String, ActiveAppSession>>>,
    processes: Arc<Mutex<HashMap<String, Child>>>,
}

impl SessionManager {
    pub fn new() -> Self {
        Self {
            sessions: Arc::new(Mutex::new(HashMap::new())),
            processes: Arc::new(Mutex::new(HashMap::new())),
        }
    }

    /// Launch or focus an app on its own isolated virtual display using the native OpenFlow Agent
    pub async fn launch_app(
        &self,
        serial: &str,
        package_name: &str,
        label: &str,
        mode: WindowDisplayMode,
    ) -> Result<()> {
        let mut sessions = self.sessions.lock().await;
        let mut processes = self.processes.lock().await;

        // If the app is already open, avoid duplicate sessions
        if let Some(existing) = sessions.get(package_name) {
            info!("App {} is already running (PID: {:?})", package_name, existing.pid);
            return Ok(());
        }

        let (width, height, dpi) = match mode {
            WindowDisplayMode::Desktop => (1280, 800, 180),
            WindowDisplayMode::Mobile => (500, 1000, 320),
            WindowDisplayMode::Gaming => (1920, 1080, 200),
        };

        let session_port = 8910 + (sessions.len() as u16);
        let window_title = format!("OpenFlow - {}", label);

        info!(
            "Starting Android App [{}] via native OpenFlow Agent on port {} ({}x{} @ {} DPI)",
            package_name, session_port, width, height, dpi
        );

        // Forward ADB port
        let _ = Command::new("adb")
            .args([
                "-s",
                serial,
                "forward",
                &format!("tcp:{}", session_port),
                &format!("tcp:{}", session_port),
            ])
            .output()
            .await;

        // Launch native agent directly via app_process
        let mut cmd = Command::new("adb");
        cmd.args([
            "-s",
            serial,
            "shell",
            &format!(
                "CLASSPATH=/data/local/tmp/openflow-agent.dex app_process / com.openflow.agent.OpenFlowAgent --port={} --width={} --height={} --dpi={} --package={}",
                session_port, width, height, dpi, package_name
            ),
        ]);

        // Spawn as an independent child process
        let child = match cmd.spawn() {
            Ok(c) => c,
            Err(e) => {
                error!("Failed to spawn OpenFlow agent process: {}", e);
                bail!("OpenFlow agent launch failed: {}", e);
            }
        };

        let pid = child.id();
        info!("Spawned OpenFlow agent session for {} with PID: {:?}", package_name, pid);

        sessions.insert(
            package_name.to_string(),
            ActiveAppSession {
                package_name: package_name.to_string(),
                label: label.to_string(),
                mode,
                pid,
                window_title,
            },
        );

        processes.insert(package_name.to_string(), child);

        // Background supervisor for this process
        let pkg_clone = package_name.to_string();
        let sessions_clone = Arc::clone(&self.sessions);
        let processes_clone = Arc::clone(&self.processes);

        tokio::spawn(async move {
            loop {
                tokio::time::sleep(tokio::time::Duration::from_millis(500)).await;
                let mut procs = processes_clone.lock().await;
                if let Some(child_proc) = procs.get_mut(&pkg_clone) {
                    match child_proc.try_wait() {
                        Ok(Some(status)) => {
                            info!("App {} process exited with status: {}", pkg_clone, status);
                            procs.remove(&pkg_clone);
                            let mut sess = sessions_clone.lock().await;
                            sess.remove(&pkg_clone);
                            break;
                        }
                        Ok(None) => {
                            // Still running
                        }
                        Err(e) => {
                            warn!("Error waiting on app {}: {}", pkg_clone, e);
                            break;
                        }
                    }
                } else {
                    break;
                }
            }
        });

        Ok(())
    }

    /// Terminate a running app session
    pub async fn stop_app(&self, package_name: &str) -> Result<()> {
        let mut processes = self.processes.lock().await;
        if let Some(mut child) = processes.remove(package_name) {
            info!("Stopping app session: {}", package_name);
            let _ = child.kill().await;
        }

        let mut sessions = self.sessions.lock().await;
        sessions.remove(package_name);
        Ok(())
    }

    /// Terminate all running Android app sessions
    pub async fn stop_all(&self) {
        let mut processes = self.processes.lock().await;
        for (pkg, mut child) in processes.drain() {
            info!("Killing Android app session {}", pkg);
            let _ = child.kill().await;
        }
        let mut sessions = self.sessions.lock().await;
        sessions.clear();
    }

    /// List active sessions
    pub async fn get_active_sessions(&self) -> Vec<ActiveAppSession> {
        let sessions = self.sessions.lock().await;
        sessions.values().cloned().collect()
    }
}
