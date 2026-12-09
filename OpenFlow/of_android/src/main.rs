// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// OpenFlow Android Subsystem - Core Daemon & CLI Entrypoint

mod adb;
mod ipc;
mod keymap;
mod session;

use adb::AdbManager;
use clap::{Parser, Subcommand};
use ipc::{IpcRequest, IpcResponse, IpcServer};
use keymap::KeymapEngine;
use session::{SessionManager, WindowDisplayMode};
use std::path::PathBuf;
use std::sync::Arc;
use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use tokio::net::UnixStream;
use tokio::sync::Mutex;
use tracing::{error, info, Level};
use tracing_subscriber::FmtSubscriber;

#[derive(Parser)]
#[command(name = "openflow-android")]
#[command(author = "vxperson and mohamadaltailouny-ux")]
#[command(version = "0.1.0")]
#[command(about = "Android seamless multi-window streaming & gaming subsystem for OpenFlow", long_about = None)]
struct Cli {
    #[command(subcommand)]
    command: Option<Commands>,
}

#[derive(Subcommand)]
enum Commands {
    /// Start the background OpenFlow Android daemon and IPC server
    Daemon,
    /// Query connected phone and running Android app windows
    Status,
    /// List all launchable user apps installed on the connected phone
    List,
    /// Launch an Android app in an independent resizable window
    Launch {
        /// Package name (e.g. com.spotify.music or com.android.chrome)
        package: String,
        /// Optional human-readable window title
        #[arg(short, long)]
        label: Option<String>,
        /// Display layout mode: desktop (default), mobile, or gaming
        #[arg(short, long, default_value = "desktop")]
        mode: String,
    },
    /// Stop and close a running Android app window
    Stop {
        /// Package name to terminate
        package: String,
    },
    /// Tune device Developer Settings for DeX / Freeform Multi-Window Mode
    Tune {
        /// Target device serial (optional if only one device is connected)
        #[arg(short, long)]
        serial: Option<String>,
    },
}

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    let subscriber = FmtSubscriber::builder()
        .with_max_level(Level::INFO)
        .with_target(false)
        .finish();
    let _ = tracing::subscriber::set_global_default(subscriber);

    let cli = Cli::parse();

    match cli.command.unwrap_or(Commands::Daemon) {
        Commands::Daemon => run_daemon().await?,
        Commands::Status => send_client_request(IpcRequest::GetStatus).await?,
        Commands::List => send_client_request(IpcRequest::ListApps).await?,
        Commands::Launch { package, label, mode } => {
            let win_mode = match mode.to_lowercase().as_str() {
                "mobile" => WindowDisplayMode::Mobile,
                "gaming" => WindowDisplayMode::Gaming,
                _ => WindowDisplayMode::Desktop,
            };
            send_client_request(IpcRequest::LaunchApp {
                package,
                label,
                mode: Some(win_mode),
            })
            .await?;
        }
        Commands::Stop { package } => {
            send_client_request(IpcRequest::StopApp { package }).await?;
        }
        Commands::Tune { serial } => {
            send_client_request(IpcRequest::TuneDevice { serial }).await?;
        }
    }

    Ok(())
}

async fn run_daemon() -> anyhow::Result<()> {
    info!("Starting OpenFlow Android Subsystem Daemon (Rust)...");

    let adb = Arc::new(AdbManager::new()?);
    if !adb.check_adb_installed().await {
        error!("ADB (android-tools) is not installed or not in PATH!");
        eprintln!("Please ensure 'android-tools' is installed via pacman.");
    }

    let session_mgr = Arc::new(SessionManager::new());
    let keymap_engine = Arc::new(Mutex::new(KeymapEngine::new()?));

    // Device auto-discovery & USB hotplug supervisor
    let adb_clone = Arc::clone(&adb);
    tokio::spawn(async move {
        let mut known_serials = Vec::new();
        loop {
            if let Ok(devices) = adb_clone.get_connected_devices().await {
                for dev in &devices {
                    if !known_serials.contains(&dev.serial) {
                        info!("New Android device connected: {} ({})", dev.model, dev.serial);
                        // Auto tune device for freeform / DeX mode
                        if !dev.is_desktop_mode_ready {
                            let _ = adb_clone.configure_device_for_desktop_mode(&dev.serial).await;
                        }
                        known_serials.push(dev.serial.clone());
                    }
                }
                known_serials.retain(|s| devices.iter().any(|d| &d.serial == s));
            }
            tokio::time::sleep(tokio::time::Duration::from_secs(3)).await;
        }
    });

    let ipc_server = IpcServer::new(adb, Arc::clone(&session_mgr), keymap_engine)?;

    // Handle Ctrl+C for clean shutdown
    let session_mgr_clone = Arc::clone(&session_mgr);
    tokio::spawn(async move {
        let _ = tokio::signal::ctrl_c().await;
        info!("Shutting down OpenFlow Android Subsystem...");
        session_mgr_clone.stop_all().await;
        std::process::exit(0);
    });

    ipc_server.run().await?;
    Ok(())
}

async fn send_client_request(req: IpcRequest) -> anyhow::Result<()> {
    let runtime_dir = std::env::var("XDG_RUNTIME_DIR")
        .map(PathBuf::from)
        .unwrap_or_else(|_| PathBuf::from("/tmp"));
    let socket_path = runtime_dir.join("openflow").join("android.sock");

    if !socket_path.exists() {
        eprintln!(
            "OpenFlow Android Daemon is not running! Start it with:\n  openflow-android daemon"
        );
        std::process::exit(1);
    }

    let stream = UnixStream::connect(&socket_path).await?;
    let (reader, mut writer) = stream.into_split();

    let mut line = serde_json::to_string(&req)?;
    line.push('\n');
    writer.write_all(line.as_bytes()).await?;
    writer.flush().await?;

    let mut reader = BufReader::new(reader);
    let mut response_line = String::new();
    reader.read_line(&mut response_line).await?;

    if let Ok(resp) = serde_json::from_str::<IpcResponse>(&response_line) {
        match resp {
            IpcResponse::Status { devices, active_sessions } => {
                println!("=== OpenFlow Android Subsystem ===");
                if devices.is_empty() {
                    println!("Status: No smartphone connected via USB");
                } else {
                    for dev in devices {
                        println!(
                            "Device: {} (Serial: {}, Battery: {}%, Charging: {})",
                            dev.model,
                            dev.serial,
                            dev.battery_level.map(|b| b.to_string()).unwrap_or_else(|| "N/A".into()),
                            dev.is_charging
                        );
                        println!(
                            "Desktop Mode Ready: {}",
                            if dev.is_desktop_mode_ready { "Yes (DeX / Freeform)" } else { "No (Run 'openflow-android tune')" }
                        );
                    }
                }
                println!("\nActive App Windows: {}", active_sessions.len());
                for sess in active_sessions {
                    println!(" - [{:?}] {} (PID: {:?})", sess.mode, sess.label, sess.pid);
                }
            }
            IpcResponse::AppsList { apps } => {
                println!("Installed Apps on Device ({} found):", apps.len());
                for app in apps {
                    let mark = if app.is_running { "[RUNNING]" } else { "         " };
                    println!(" {} {} ({})", mark, app.label, app.package_name);
                }
            }
            IpcResponse::Ok { message } => {
                println!("Success: {}", message);
            }
            IpcResponse::Error { error } => {
                eprintln!("Error: {}", error);
            }
        }
    } else {
        println!("{}", response_line.trim());
    }

    Ok(())
}
