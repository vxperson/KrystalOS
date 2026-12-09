// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// OpenFlow Android Subsystem - ADB Communication & Device Manager

use anyhow::{bail, Context, Result};
use serde::{Deserialize, Serialize};
use std::path::{Path, PathBuf};
use std::process::Stdio;
use tokio::process::Command;
use tracing::{debug, error, info, warn};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DeviceInfo {
    pub serial: String,
    pub model: String,
    pub product: String,
    pub battery_level: Option<u8>,
    pub is_charging: bool,
    pub is_desktop_mode_ready: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AppInfo {
    pub package_name: String,
    pub label: String,
    pub icon_path: Option<String>,
    pub apk_path: String,
    pub is_running: bool,
}

pub struct AdbManager {
    adb_path: String,
    cache_dir: PathBuf,
}

impl AdbManager {
    pub fn new() -> Result<Self> {
        let adb_path = "adb".to_string();
        let cache_base = std::env::var("XDG_CACHE_HOME")
            .map(PathBuf::from)
            .unwrap_or_else(|_| {
                dirs_fallback().unwrap_or_else(|| PathBuf::from("/tmp"))
            });
        let cache_dir = cache_base.join("openflow").join("android").join("icons");
        std::fs::create_dir_all(&cache_dir)?;

        Ok(Self {
            adb_path,
            cache_dir,
        })
    }

    /// Check if ADB is installed and accessible
    pub async fn check_adb_installed(&self) -> bool {
        Command::new(&self.adb_path)
            .arg("version")
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status()
            .await
            .map(|s| s.success())
            .unwrap_or(false)
    }

    /// List connected devices via `adb devices -l`
    pub async fn get_connected_devices(&self) -> Result<Vec<DeviceInfo>> {
        let output = Command::new(&self.adb_path)
            .args(["devices", "-l"])
            .output()
            .await
            .context("Failed to execute adb devices")?;

        let stdout = String::from_utf8_lossy(&output.stdout);
        let mut devices = Vec::new();

        for line in stdout.lines().skip(1) {
            let line = line.trim();
            if line.is_empty() {
                continue;
            }

            let parts: Vec<&str> = line.split_whitespace().collect();
            if parts.len() >= 2 && parts[1] == "device" {
                let serial = parts[0].to_string();
                let mut model = "Android Device".to_string();
                let mut product = "Unknown".to_string();

                for part in parts.iter().skip(2) {
                    if let Some(m) = part.strip_prefix("model:") {
                        model = m.replace('_', " ");
                    } else if let Some(p) = part.strip_prefix("product:") {
                        product = p.to_string();
                    }
                }

                let (battery_level, is_charging) = self.get_battery_status(&serial).await.unwrap_or((None, false));
                let is_desktop_mode_ready = self.is_device_configured(&serial).await.unwrap_or(false);

                devices.push(DeviceInfo {
                    serial,
                    model,
                    product,
                    battery_level,
                    is_charging,
                    is_desktop_mode_ready,
                });
            }
        }

        Ok(devices)
    }

    /// Check if freeform and desktop mode flags are active on the device
    pub async fn is_device_configured(&self, serial: &str) -> Result<bool> {
        let output = Command::new(&self.adb_path)
            .args([
                "-s",
                serial,
                "shell",
                "settings",
                "get",
                "global",
                "force_resizable_activities",
            ])
            .output()
            .await?;

        let val = String::from_utf8_lossy(&output.stdout).trim().to_string();
        Ok(val == "1")
    }

    /// Auto-tune device for Samsung DeX / Desktop Freeform Mode
    pub async fn configure_device_for_desktop_mode(&self, serial: &str) -> Result<()> {
        info!("Tuning Android device {} for OpenFlow desktop mode...", serial);

        // 1. Force desktop mode on secondary / virtual displays
        self.run_shell(serial, &["settings", "put", "global", "force_desktop_mode_on_external_displays", "1"]).await?;
        // 2. Enable freeform window support
        self.run_shell(serial, &["settings", "put", "global", "enable_freeform_support", "1"]).await?;
        // 3. Force all activities to be resizable (allows resizing any app window)
        self.run_shell(serial, &["settings", "put", "global", "force_resizable_activities", "1"]).await?;
        // 4. Disable orientation lock / ignore orientation requests so windows can freely resize
        let _ = self.run_shell(serial, &["wm", "set-ignore-orientation-request", "true"]).await;

        // 5. Deploy native OpenFlow Android Agent DEX binary
        self.ensure_agent_installed(serial).await?;

        info!("Device {} successfully configured for responsive desktop mode", serial);
        Ok(())
    }

    /// Deploy openflow-agent.dex to the smartphone /data/local/tmp
    pub async fn ensure_agent_installed(&self, serial: &str) -> Result<()> {
        let agent_path = Path::new("/usr/share/openflow/openflow-agent.dex");
        let fallback_path = Path::new("agent/openflow-agent.dex");
        
        let path_to_push = if agent_path.exists() {
            agent_path
        } else if fallback_path.exists() {
            fallback_path
        } else {
            warn!("openflow-agent.dex not found in standard paths, assuming pre-pushed to device");
            return Ok(());
        };

        let output = Command::new(&self.adb_path)
            .args(["-s", serial, "push", path_to_push.to_str().unwrap(), "/data/local/tmp/openflow-agent.dex"])
            .output()
            .await?;

        if output.status.success() {
            info!("Deployed openflow-agent.dex to device {}", serial);
        }
        Ok(())
    }

    /// Query battery status
    pub async fn get_battery_status(&self, serial: &str) -> Result<(Option<u8>, bool)> {
        let output = Command::new(&self.adb_path)
            .args(["-s", serial, "shell", "dumpsys", "battery"])
            .output()
            .await?;

        let text = String::from_utf8_lossy(&output.stdout);
        let mut level = None;
        let mut charging = false;

        for line in text.lines() {
            let line = line.trim();
            if let Some(val) = line.strip_prefix("level:") {
                level = val.trim().parse::<u8>().ok();
            } else if let Some(val) = line.strip_prefix("status:") {
                let status_code = val.trim().parse::<u8>().unwrap_or(0);
                charging = status_code == 2 || status_code == 5; // Charging or Full
            }
        }

        Ok((level, charging))
    }

    /// List 3rd-party user-installed apps with their labels and APK paths
    pub async fn list_user_apps(&self, serial: &str) -> Result<Vec<AppInfo>> {
        let output = Command::new(&self.adb_path)
            .args(["-s", serial, "shell", "pm", "list", "packages", "-3", "-f"])
            .output()
            .await?;

        let text = String::from_utf8_lossy(&output.stdout);
        let mut apps = Vec::new();

        for line in text.lines() {
            let line = line.trim();
            // Format: package:/data/app/.../base.apk=com.example.app
            if let Some(content) = line.strip_prefix("package:") {
                if let Some((apk_path, package_name)) = content.rsplit_once('=') {
                    let package = package_name.trim().to_string();
                    let label = self.clean_package_label(&package);
                    let cached_icon = self.get_cached_icon_path(&package);

                    apps.push(AppInfo {
                        package_name: package,
                        label,
                        icon_path: cached_icon.map(|p| p.to_string_lossy().to_string()),
                        apk_path: apk_path.trim().to_string(),
                        is_running: false,
                    });
                }
            }
        }

        // Sort alphabetically by label
        apps.sort_by(|a, b| a.label.to_lowercase().cmp(&b.label.to_lowercase()));
        Ok(apps)
    }

    /// Extract an app icon using a lightweight extraction helper or fallback icon
    pub async fn ensure_app_icon(&self, serial: &str, app: &mut AppInfo) -> Result<()> {
        let target_icon = self.cache_dir.join(format!("{}.png", app.package_name));
        if target_icon.exists() {
            app.icon_path = Some(target_icon.to_string_lossy().to_string());
            return Ok(());
        }

        // Pull the icon or generate an initial placeholder
        debug!("Extracting icon for {}", app.package_name);
        if let Err(e) = self.extract_icon_from_apk(serial, &app.apk_path, &target_icon).await {
            warn!("Could not extract raw icon for {}: {}. Generating fallback.", app.package_name, e);
            self.generate_fallback_icon(&app.label, &target_icon)?;
        }

        if target_icon.exists() {
            app.icon_path = Some(target_icon.to_string_lossy().to_string());
        }

        Ok(())
    }

    async fn extract_icon_from_apk(&self, serial: &str, apk_path: &str, out_file: &Path) -> Result<()> {
        // Use a temporary file to inspect or extract
        let temp_dir = std::env::temp_dir().join(format!("of_icon_{}", std::process::id()));
        std::fs::create_dir_all(&temp_dir)?;

        let temp_apk = temp_dir.join("base.apk");
        let pull_res = Command::new(&self.adb_path)
            .args(["-s", serial, "pull", apk_path, temp_apk.to_str().unwrap()])
            .output()
            .await?;

        if !pull_res.status.success() || !temp_apk.exists() {
            let _ = std::fs::remove_dir_all(&temp_dir);
            bail!("Failed to pull APK from device");
        }

        // Extract res/mipmap or res/drawable icon from the APK zip archive
        let extract_result = Self::find_and_extract_icon_from_zip(&temp_apk, out_file);
        let _ = std::fs::remove_dir_all(&temp_dir);
        extract_result
    }

    fn find_and_extract_icon_from_zip(apk_file: &Path, out_file: &Path) -> Result<()> {
        let file = std::fs::File::open(apk_file)?;
        let mut archive = zip::ZipArchive::new(file)?;

        let mut candidate_index: Option<usize> = None;
        let mut max_size: u64 = 0;

        for i in 0..archive.len() {
            let entry = archive.by_index(i)?;
            let name = entry.name().to_lowercase();
            if (name.contains("ic_launcher") || name.contains("app_icon") || name.contains("icon"))
                && (name.ends_with(".png") || name.ends_with(".webp"))
            {
                // Prefer higher resolution mipmap
                if entry.size() > max_size {
                    max_size = entry.size();
                    candidate_index = Some(i);
                }
            }
        }

        if let Some(idx) = candidate_index {
            let mut entry = archive.by_index(idx)?;
            let mut out = std::fs::File::create(out_file)?;
            std::io::copy(&mut entry, &mut out)?;
            Ok(())
        } else {
            bail!("No standard PNG/WEBP icon found in APK")
        }
    }

    fn generate_fallback_icon(&self, label: &str, out_file: &Path) -> Result<()> {
        // Create a 64x64 colored glass-styled square with the initial letter
        let initial = label.chars().next().unwrap_or('A');
        let img = image::RgbaImage::from_fn(64, 64, |x, y| {
            let border = x < 2 || x >= 62 || y < 2 || y >= 62;
            if border {
                image::Rgba([110, 168, 254, 200]) // OpenFlow accent #6ea8fe
            } else {
                image::Rgba([27, 34, 44, 220]) // OpenFlow surface #1b222c
            }
        });
        img.save(out_file)?;
        Ok(())
    }

    fn clean_package_label(&self, package: &str) -> String {
        let last = package.split('.').last().unwrap_or(package);
        let mut chars = last.chars();
        match chars.next() {
            None => String::new(),
            Some(f) => f.to_uppercase().collect::<String>() + chars.as_str(),
        }
    }

    fn get_cached_icon_path(&self, package: &str) -> Option<PathBuf> {
        let p = self.cache_dir.join(format!("{}.png", package));
        if p.exists() {
            Some(p)
        } else {
            None
        }
    }

    /// Execute an ADB shell command
    async fn run_shell(&self, serial: &str, args: &[&str]) -> Result<String> {
        let mut cmd = Command::new(&self.adb_path);
        cmd.arg("-s").arg(serial).arg("shell");
        for a in args {
            cmd.arg(a);
        }
        let output = cmd.output().await?;
        if output.status.success() {
            Ok(String::from_utf8_lossy(&output.stdout).trim().to_string())
        } else {
            bail!("ADB shell error: {}", String::from_utf8_lossy(&output.stderr))
        }
    }

    /// Touch injection for gaming keymapper
    pub async fn inject_tap(&self, serial: &str, x: u32, y: u32) -> Result<()> {
        self.run_shell(serial, &["input", "tap", &x.to_string(), &y.to_string()]).await?;
        Ok(())
    }

    pub async fn inject_swipe(&self, serial: &str, x1: u32, y1: u32, x2: u32, y2: u32, ms: u32) -> Result<()> {
        self.run_shell(serial, &[
            "input",
            "swipe",
            &x1.to_string(),
            &y1.to_string(),
            &x2.to_string(),
            &y2.to_string(),
            &ms.to_string(),
        ]).await?;
        Ok(())
    }
}

fn dirs_fallback() -> Option<PathBuf> {
    std::env::var("HOME").ok().map(|h| PathBuf::from(h).join(".cache"))
}
