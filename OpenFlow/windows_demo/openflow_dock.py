# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 vxperson and mohamadaltailouny-ux
#
# OpenFlow Liquid Glass Dock for PC & Windows Demo

import http.server
import json
import os
import subprocess
import sys
import threading
import urllib.parse

ADB_PATH = r"C:\Users\moham\AppData\Local\Android\Sdk\platform-tools\adb.exe"
SCRCPY_PATH = r"C:\Users\moham\.gemini\antigravity\scratch\scrcpy-win64-v5.0.1\scrcpy.exe"
SERIAL = "10AF1A1UH7001UZ"
PORT = 8765

# Popular / Favorite apps on the user's phone for priority pin in the dock
FAVORITES = [
    {"name": "YouTube", "pkg": "com.google.android.youtube", "icon": "📺", "mode": "tablet"},
    {"name": "YouTube (Web)", "pkg": "com.sec.android.app.sbrowser", "icon": "🌐", "mode": "desktop_web"},
    {"name": "Brawl Stars", "pkg": "com.supercell.brawlstars", "icon": "⭐", "mode": "gaming"},
    {"name": "Call of Duty", "pkg": "com.activision.callofduty.shooter", "icon": "🎯", "mode": "gaming"},
    {"name": "Fortnite", "pkg": "com.epicgames.fortnite", "icon": "⚡", "mode": "gaming"},
    {"name": "Pojav (Minecraft)", "pkg": "net.kdt.pojavlaunch.debug", "icon": "⛏️", "mode": "gaming"},
    {"name": "WhatsApp", "pkg": "com.whatsapp", "icon": "💬", "mode": "tablet"},
    {"name": "Discord", "pkg": "com.discord", "icon": "🎧", "mode": "tablet"},
    {"name": "ChatGPT", "pkg": "com.openai.chatgpt", "icon": "🧠", "mode": "tablet"},
    {"name": "Claude", "pkg": "com.anthropic.claude", "icon": "✨", "mode": "tablet"},
    {"name": "Studyflix", "pkg": "de.studyflix.studyflix", "icon": "📚", "mode": "tablet"},
    {"name": "Chess", "pkg": "com.chess", "icon": "♟️", "mode": "tablet"},
]

def run_adb(args):
    try:
        cmd = [ADB_PATH, "-s", SERIAL] + args
        res = subprocess.check_output(cmd, stderr=subprocess.STDOUT, timeout=5).decode(errors="ignore")
        return res.strip()
    except Exception as e:
        return ""

RUNNING_SESSIONS = {}

def launch_scrcpy_app(pkg, mode):
    # Ensure Android Desktop / Freeform windowing tweaks are active on vivo V2415
    run_adb(["shell", "settings", "put", "global", "enable_freeform_support", "1"])
    run_adb(["shell", "settings", "put", "global", "force_resizable_activities", "1"])
    run_adb(["shell", "settings", "put", "global", "force_desktop_mode_on_external_displays", "1"])
    run_adb(["shell", "wm", "set-ignore-orientation-request", "true"])
    
    # If this specific app is already running, avoid duplicate launches
    if pkg in RUNNING_SESSIONS:
        proc = RUNNING_SESSIONS[pkg]
        if proc.poll() is None:
            print(f"[OpenFlow] App {pkg} is already running in its own window.")
            return

    # Base scrcpy arguments for seamless, borderless, resizable multi-window desktop integration
    base_args = [
        SCRCPY_PATH, "-s", SERIAL,
        "-x",  # --flex-display: Continuously resize the virtual display to match the desktop window!
        "--no-vd-system-decorations",  # Hide Android status bar & nav bar for pure native desktop look
        "--stay-awake",
        "--video-codec=h264",
        "--max-fps=60"
    ]
    
    if mode == "desktop_web":
        # Launch Samsung Browser directly to YouTube Desktop Web (DeX style)
        run_adb(["shell", "am", "start", "-a", "android.intent.action.VIEW", "-d", "https://www.youtube.com", "com.sec.android.app.sbrowser"])
        cmd = base_args + [
            "--new-display=1600x900/180",
            "--window-title=OpenFlow - YouTube (Desktop Web View)"
        ]
    elif mode == "tablet":
        # 1440x900 at 180 DPI triggers native tablet/DeX multi-pane layouts across apps (WhatsApp, YouTube, etc.)
        cmd = base_args + [
            "--new-display=1440x900/180",
            f"--start-app={pkg}",
            f"--window-title=OpenFlow - {pkg}"
        ]
    elif mode == "gaming":
        # Gaming mode with high frame rate and direct touch canvas
        cmd = base_args + [
            "--new-display=1920x1080/200",
            f"--start-app={pkg}",
            f"--window-title=OpenFlow - {pkg} (Gaming Mode)"
        ]
    else:
        cmd = base_args + [
            "--new-display=1280x800/160",
            f"--start-app={pkg}",
            f"--window-title=OpenFlow - {pkg}"
        ]
        
    print(f"[OpenFlow] Launching {pkg} with: {' '.join(cmd)}")
    proc = subprocess.Popen(cmd, creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    RUNNING_SESSIONS[pkg] = proc

class DockHandler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        url = urllib.parse.urlparse(self.path)
        params = urllib.parse.parse_qs(url.query)

        if url.path == "/":
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(HTML_PAGE.encode("utf-8"))
        elif url.path == "/api/launch":
            pkg = params.get("pkg", [""])[0]
            mode = params.get("mode", ["tablet"])[0]
            if pkg:
                threading.Thread(target=launch_scrcpy_app, args=(pkg, mode)).start()
                self.send_response(200)
                self.send_header("Content-Type", "application/json")
                self.end_headers()
                self.wfile.write(json.dumps({"status": "ok", "launched": pkg}).encode())
            else:
                self.send_response(400)
                self.end_headers()
        elif url.path == "/api/status":
            batt = run_adb(["shell", "dumpsys", "battery"])
            level = "N/A"
            for line in batt.splitlines():
                if "level:" in line:
                    level = line.split(":")[-1].strip() + "%"
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(json.dumps({"model": "vivo V2415", "battery": level, "status": "Connected"}).encode())
        else:
            self.send_response(404)
            self.end_headers()

HTML_PAGE = """<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="utf-8">
<title>OpenFlow Liquid Glass Dock</title>
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; user-select: none; }
  body {
    background: transparent;
    overflow: hidden;
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    display: flex;
    justify-content: center;
    align-items: flex-end;
    height: 100vh;
    padding-bottom: 8px;
  }
  .dock-container {
    display: flex;
    align-items: center;
    background: rgba(16, 21, 28, 0.72);
    backdrop-filter: blur(28px) saturate(180%);
    -webkit-backdrop-filter: blur(28px) saturate(180%);
    border: 1px solid rgba(255, 255, 255, 0.18);
    box-shadow: 0 16px 40px rgba(0, 0, 0, 0.5), inset 0 1px 0 rgba(255, 255, 255, 0.25);
    border-radius: 24px;
    padding: 6px 14px;
    gap: 8px;
  }
  .device-badge {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 6px 10px;
    background: rgba(110, 168, 254, 0.15);
    border: 1px solid rgba(110, 168, 254, 0.4);
    border-radius: 16px;
    color: #e6edf3;
    font-size: 11px;
    font-weight: 500;
  }
  .separator {
    width: 1px;
    height: 32px;
    background: rgba(255, 255, 255, 0.15);
    margin: 0 4px;
  }
  .dock-item {
    position: relative;
    width: 48px;
    height: 48px;
    display: flex;
    align-items: center;
    justify-content: center;
    background: rgba(255, 255, 255, 0.05);
    border-radius: 14px;
    font-size: 24px;
    cursor: pointer;
    transition: transform 0.15s cubic-bezier(0.2, 0, 0, 1), background 0.15s;
  }
  .dock-item:hover {
    transform: scale(1.28) translateY(-8px);
    background: rgba(255, 255, 255, 0.18);
    box-shadow: 0 8px 20px rgba(0, 0, 0, 0.3);
  }
  .dock-item:active {
    transform: scale(1.1) translateY(-2px);
  }
  .tooltip {
    position: absolute;
    bottom: 58px;
    background: rgba(27, 34, 44, 0.95);
    color: #e6edf3;
    padding: 4px 8px;
    border-radius: 8px;
    font-size: 11px;
    white-space: nowrap;
    pointer-events: none;
    opacity: 0;
    transition: opacity 0.15s;
    border: 1px solid rgba(255, 255, 255, 0.15);
    box-shadow: 0 4px 12px rgba(0, 0, 0, 0.4);
  }
  .dock-item:hover .tooltip {
    opacity: 1;
  }
  .indicator {
    position: absolute;
    bottom: 2px;
    width: 4px;
    height: 4px;
    background: #6ea8fe;
    border-radius: 50%;
  }
</style>
</head>
<body>
  <div class="dock-container">
    <div class="device-badge">
      <span>📱</span>
      <span id="devName">vivo V2415</span>
      <span id="devBatt" style="color: #6ea8fe; font-weight: bold;">--%</span>
    </div>
    <div class="separator"></div>
    <div id="dockItems" style="display: flex; gap: 8px;"></div>
  </div>

  <script>
    const apps = """ + json.dumps(FAVORITES) + """;
    const container = document.getElementById('dockItems');
    
    apps.forEach(app => {
      const el = document.createElement('div');
      el.className = 'dock-item';
      el.innerHTML = `
        <span>${app.icon}</span>
        <div class="tooltip">${app.name} (${app.mode === 'desktop_web' ? 'Desktop Web' : app.mode})</div>
        <div class="indicator"></div>
      `;
      el.onclick = () => {
        fetch(`/api/launch?pkg=${encodeURIComponent(app.pkg)}&mode=${encodeURIComponent(app.mode)}`);
      };
      container.appendChild(el);
    });

    // Update battery status
    function updateStatus() {
      fetch('/api/status').then(r => r.json()).then(d => {
        document.getElementById('devName').innerText = d.model;
        document.getElementById('devBatt').innerText = d.battery;
      }).catch(() => {});
    }
    updateStatus();
    setInterval(updateStatus, 5000);
  </script>
</body>
</html>
"""

def main():
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), DockHandler)
    print(f"[OpenFlow] Liquid Glass Dock running on http://127.0.0.1:{PORT}")
    
    # Launch Edge in Frameless App Mode as floating bottom dock
    edge_bin = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
    if os.path.exists(edge_bin):
        edge_cmd = [
            edge_bin,
            f"--app=http://127.0.0.1:{PORT}",
            "--window-size=920,86",
            "--window-position=500,960"
        ]
        subprocess.Popen(edge_cmd)
        
    server.serve_forever()

if __name__ == "__main__":
    main()
