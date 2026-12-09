// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// OpenFlow Android Subsystem - Unix Domain Socket IPC for Quickshell & Desktop

use crate::adb::{AdbManager, AppInfo, DeviceInfo};
use crate::keymap::{KeymapEngine, KeymapProfile};
use crate::session::{ActiveAppSession, SessionManager, WindowDisplayMode};
use anyhow::{Context, Result};
use serde::{Deserialize, Serialize};
use std::path::PathBuf;
use std::sync::Arc;
use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use tokio::net::{UnixListener, UnixStream};
use tokio::sync::Mutex;
use tracing::{error, info, warn};

#[derive(Debug, Deserialize)]
#[serde(tag = "cmd", rename_all = "snake_case")]
pub enum IpcRequest {
    GetStatus,
    ListApps,
    LaunchApp {
        package: String,
        label: Option<String>,
        mode: Option<WindowDisplayMode>,
    },
    StopApp {
        package: String,
    },
    TuneDevice {
        serial: Option<String>,
    },
    SaveKeymap {
        profile: KeymapProfile,
    },
}

#[derive(Debug, Serialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum IpcResponse {
    Status {
        devices: Vec<DeviceInfo>,
        active_sessions: Vec<ActiveAppSession>,
    },
    AppsList {
        apps: Vec<AppInfo>,
    },
    Ok {
        message: String,
    },
    Error {
        error: String,
    },
}

pub struct IpcServer {
    socket_path: PathBuf,
    adb: Arc<AdbManager>,
    session_mgr: Arc<SessionManager>,
    keymap_engine: Arc<Mutex<KeymapEngine>>,
}

impl IpcServer {
    pub fn new(
        adb: Arc<AdbManager>,
        session_mgr: Arc<SessionManager>,
        keymap_engine: Arc<Mutex<KeymapEngine>>,
    ) -> Result<Self> {
        let runtime_dir = std::env::var("XDG_RUNTIME_DIR")
            .map(PathBuf::from)
            .unwrap_or_else(|_| PathBuf::from("/tmp"));
        let sock_dir = runtime_dir.join("openflow");
        std::fs::create_dir_all(&sock_dir)?;
        let socket_path = sock_dir.join("android.sock");

        Ok(Self {
            socket_path,
            adb,
            session_mgr,
            keymap_engine,
        })
    }

    pub async fn run(&self) -> Result<()> {
        if self.socket_path.exists() {
            let _ = std::fs::remove_file(&self.socket_path);
        }

        let listener = UnixListener::bind(&self.socket_path)
            .with_context(|| format!("Failed to bind unix socket at {:?}", self.socket_path))?;

        info!("OpenFlow Android IPC listening on {:?}", self.socket_path);

        loop {
            match listener.accept().await {
                Ok((stream, _)) => {
                    let adb = Arc::clone(&self.adb);
                    let session_mgr = Arc::clone(&self.session_mgr);
                    let keymap_engine = Arc::clone(&self.keymap_engine);

                    tokio::spawn(async move {
                        if let Err(e) = Self::handle_connection(stream, adb, session_mgr, keymap_engine).await {
                            warn!("IPC Client error: {}", e);
                        }
                    });
                }
                Err(e) => {
                    error!("Error accepting IPC socket connection: {}", e);
                }
            }
        }
    }

    async fn handle_connection(
        stream: UnixStream,
        adb: Arc<AdbManager>,
        session_mgr: Arc<SessionManager>,
        keymap_engine: Arc<Mutex<KeymapEngine>>,
    ) -> Result<()> {
        let (reader, mut writer) = stream.into_split();
        let mut lines = BufReader::new(reader).lines();

        while let Some(line) = lines.next_line().await? {
            let line = line.trim();
            if line.is_empty() {
                continue;
            }

            let response = match serde_json::from_str::<IpcRequest>(line) {
                Ok(req) => match req {
                    IpcRequest::GetStatus => {
                        let devices = adb.get_connected_devices().await.unwrap_or_default();
                        let active_sessions = session_mgr.get_active_sessions().await;
                        IpcResponse::Status {
                            devices,
                            active_sessions,
                        }
                    }
                    IpcRequest::ListApps => {
                        let devices = adb.get_connected_devices().await.unwrap_or_default();
                        if let Some(dev) = devices.first() {
                            match adb.list_user_apps(&dev.serial).await {
                                Ok(mut apps) => {
                                    let active = session_mgr.get_active_sessions().await;
                                    for app in apps.iter_mut() {
                                        app.is_running = active.iter().any(|s| s.package_name == app.package_name);
                                        let _ = adb.ensure_app_icon(&dev.serial, app).await;
                                    }
                                    IpcResponse::AppsList { apps }
                                }
                                Err(e) => IpcResponse::Error { error: e.to_string() },
                            }
                        } else {
                            IpcResponse::AppsList { apps: Vec::new() }
                        }
                    }
                    IpcRequest::LaunchApp { package, label, mode } => {
                        let devices = adb.get_connected_devices().await.unwrap_or_default();
                        if let Some(dev) = devices.first() {
                            let display_mode = mode.unwrap_or(WindowDisplayMode::Desktop);
                            let app_label = label.unwrap_or_else(|| package.clone());
                            match session_mgr.launch_app(&dev.serial, &package, &app_label, display_mode).await {
                                Ok(_) => IpcResponse::Ok {
                                    message: format!("Launched {} in {:?} mode", package, display_mode),
                                },
                                Err(e) => IpcResponse::Error { error: e.to_string() },
                            }
                        } else {
                            IpcResponse::Error {
                                error: "No Android device connected via USB".to_string(),
                            }
                        }
                    }
                    IpcRequest::StopApp { package } => {
                        let _ = session_mgr.stop_app(&package).await;
                        IpcResponse::Ok {
                            message: format!("Stopped {}", package),
                        }
                    }
                    IpcRequest::TuneDevice { serial } => {
                        let devices = adb.get_connected_devices().await.unwrap_or_default();
                        let target_serial = serial.or_else(|| devices.first().map(|d| d.serial.clone()));
                        if let Some(ser) = target_serial {
                            match adb.configure_device_for_desktop_mode(&ser).await {
                                Ok(_) => IpcResponse::Ok {
                                    message: format!("Device {} tuned for desktop mode", ser),
                                },
                                Err(e) => IpcResponse::Error { error: e.to_string() },
                            }
                        } else {
                            IpcResponse::Error {
                                error: "No device connected".to_string(),
                            }
                        }
                    }
                    IpcRequest::SaveKeymap { profile } => {
                        let mut km = keymap_engine.lock().await;
                        match km.save_profile(profile) {
                            Ok(_) => IpcResponse::Ok {
                                message: "Keymap saved successfully".to_string(),
                            },
                            Err(e) => IpcResponse::Error { error: e.to_string() },
                        }
                    }
                },
                Err(e) => IpcResponse::Error {
                    error: format!("Invalid JSON request: {}", e),
                },
            };

            let mut out = serde_json::to_string(&response)?;
            out.push('\n');
            writer.write_all(out.as_bytes()).await?;
            writer.flush().await?;
        }

        Ok(())
    }
}
