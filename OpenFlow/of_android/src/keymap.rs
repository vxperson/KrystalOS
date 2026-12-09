// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// OpenFlow Android Subsystem - Gaming Input & Keymapping Engine

use anyhow::{bail, Result};
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use tracing::{debug, info, warn};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NormalizedPoint {
    /// 0.0 to 1.0 (relative screen width)
    pub x: f32,
    /// 0.0 to 1.0 (relative screen height)
    pub y: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DPadMapping {
    pub up: String,
    pub down: String,
    pub left: String,
    pub right: String,
    pub center: NormalizedPoint,
    pub radius: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ButtonMapping {
    pub key: String,
    pub position: NormalizedPoint,
    pub label: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AimModeConfig {
    pub toggle_key: String,
    pub center: NormalizedPoint,
    pub sensitivity: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct KeymapProfile {
    pub profile_name: String,
    pub target_package: String,
    pub dpad: Option<DPadMapping>,
    pub buttons: Vec<ButtonMapping>,
    pub aim_mode: Option<AimModeConfig>,
}

pub struct KeymapEngine {
    config_dir: PathBuf,
    profiles: HashMap<String, KeymapProfile>,
}

impl KeymapEngine {
    pub fn new() -> Result<Self> {
        let config_base = std::env::var("XDG_CONFIG_HOME")
            .map(PathBuf::from)
            .unwrap_or_else(|_| {
                std::env::var("HOME")
                    .map(|h| PathBuf::from(h).join(".config"))
                    .unwrap_or_else(|_| PathBuf::from("/etc"))
            });

        let config_dir = config_base.join("openflow").join("android").join("keymaps");
        std::fs::create_dir_all(&config_dir)?;

        let mut engine = Self {
            config_dir,
            profiles: HashMap::new(),
        };

        engine.load_builtin_profiles();
        let _ = engine.scan_user_profiles();

        Ok(engine)
    }

    fn load_builtin_profiles(&mut self) {
        // Built-in standard WASD shooter profile
        let wasd_profile = KeymapProfile {
            profile_name: "Standard WASD Shooter".to_string(),
            target_package: "default_shooter".to_string(),
            dpad: Some(DPadMapping {
                up: "KeyW".to_string(),
                down: "KeyS".to_string(),
                left: "KeyA".to_string(),
                right: "KeyD".to_string(),
                center: NormalizedPoint { x: 0.20, y: 0.75 },
                radius: 0.12,
            }),
            buttons: vec![
                ButtonMapping {
                    key: "Space".to_string(),
                    position: NormalizedPoint { x: 0.88, y: 0.75 },
                    label: "Jump".to_string(),
                },
                ButtonMapping {
                    key: "KeyC".to_string(),
                    position: NormalizedPoint { x: 0.80, y: 0.88 },
                    label: "Crouch".to_string(),
                },
                ButtonMapping {
                    key: "KeyR".to_string(),
                    position: NormalizedPoint { x: 0.75, y: 0.75 },
                    label: "Reload".to_string(),
                },
                ButtonMapping {
                    key: "ShiftLeft".to_string(),
                    position: NormalizedPoint { x: 0.20, y: 0.55 },
                    label: "Sprint".to_string(),
                },
            ],
            aim_mode: Some(AimModeConfig {
                toggle_key: "ControlLeft".to_string(),
                center: NormalizedPoint { x: 0.70, y: 0.50 },
                sensitivity: 1.0,
            }),
        };

        self.profiles.insert(wasd_profile.target_package.clone(), wasd_profile);
    }

    pub fn scan_user_profiles(&mut self) -> Result<()> {
        if !self.config_dir.exists() {
            return Ok(());
        }

        for entry in std::fs::read_dir(&self.config_dir)? {
            let entry = entry?;
            let path = entry.path();
            if path.extension().and_then(|s| s.to_str()) == Some("json") {
                if let Ok(content) = std::fs::read_to_string(&path) {
                    if let Ok(profile) = serde_json::from_str::<KeymapProfile>(&content) {
                        info!("Loaded keymap profile: {} for {}", profile.profile_name, profile.target_package);
                        self.profiles.insert(profile.target_package.clone(), profile);
                    }
                }
            }
        }

        Ok(())
    }

    pub fn get_profile_for_package(&self, package: &str) -> Option<&KeymapProfile> {
        self.profiles.get(package).or_else(|| self.profiles.get("default_shooter"))
    }

    pub fn save_profile(&mut self, profile: KeymapProfile) -> Result<()> {
        let file_path = self.config_dir.join(format!("{}.json", profile.target_package));
        let json = serde_json::to_string_pretty(&profile)?;
        std::fs::write(&file_path, json)?;
        self.profiles.insert(profile.target_package.clone(), profile);
        info!("Saved keymap profile to {:?}", file_path);
        Ok(())
    }

    /// Calculate physical pixel touch coordinates from normalized screen point
    pub fn to_pixel_coords(point: &NormalizedPoint, screen_w: u32, screen_h: u32) -> (u32, u32) {
        let x = (point.x.clamp(0.0, 1.0) * screen_w as f32).round() as u32;
        let y = (point.y.clamp(0.0, 1.0) * screen_h as f32).round() as u32;
        (x, y)
    }
}
