// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Right-click menu for Krystal Files. Coordinates are local to the file explorer
// surface; callers must use mapToItem(surface, ...) rather than global pixels.
import Quickshell
import QtQuick
import qs.common as KM

// Files' menu controller. The shared popup window owns the blur surface and
// row rendering; this component builds the real file actions.
KM.KrystalContextMenuWindow {
    id: menu

    property var explorer: null
    property int index: -1
    property string path: ""
    property bool isDir: false

    function showAt(px, py, rowIndex) {
        const targetIndex = rowIndex;
        const entry = rowIndex >= 0 && menu.explorer
            ? menu.explorer.visibleEntries[rowIndex] : null;
        const targetPath = entry ? entry.path
            : (menu.explorer ? menu.explorer.currentPath : "");
        const targetIsDir = entry ? entry.isDir : true;
        const name = String(targetPath || "").split("/").pop() || targetPath;

        menu.index = targetIndex;
        menu.path = targetPath;
        menu.isDir = targetIsDir;

        const rows = [];
        if (entry) {
            rows.push({
                label: targetIsDir ? "Open Folder" : "Open",
                hint: "Enter",
                run: function() {
                    menu.explorer.activate(targetIndex);
                    menu.close();
                }
            });
            if (!targetIsDir) {
                rows.push({
                    label: KM.Viewer.kindFor(targetPath)
                        ? "Open in Krystal Viewer" : "Open With…",
                    hint: "",
                    run: function() {
                        if (KM.Viewer.kindFor(targetPath)) {
                            menu.explorer.launch(targetPath);
                        } else {
                            menu.explorer.launchExternal(targetPath);
                        }
                        menu.close();
                    }
                });
            }
            rows.push({
                label: "Compress…",
                hint: "",
                run: function() {
                    menu.explorer.compress(targetPath);
                    menu.close();
                }
            });
            rows.push({
                label: targetIsDir ? "Copy Directory" : "Copy",
                hint: "Ctrl+C",
                run: function() {
                    menu.explorer.copyItem(targetPath);
                    menu.close();
                }
            });
        }
        rows.push({
            label: "Paste",
            hint: "Ctrl+V",
            enabled: !!menu.explorer.clipboardPath,
            run: function() {
                menu.explorer.paste();
                menu.close();
            }
        });
        if (entry) {
            rows.push({
                label: "Delete",
                hint: "Del",
                run: function() {
                    menu.explorer.remove(targetPath);
                    menu.close();
                }
            });
        }
        rows.push({
            label: "Copy Path",
            hint: "Ctrl+C",
            run: function() {
                Quickshell.clipboardText = targetPath;
                menu.close();
            }
        });
        if (entry) {
            rows.push({
                label: "Copy Name",
                hint: "",
                run: function() {
                    Quickshell.clipboardText = name;
                    menu.close();
                }
            });
        }
        rows.push({
            label: "Parent Folder",
            hint: "Alt+↑",
            run: function() {
                menu.explorer.openPath(
                    menu.explorer.parentPath(menu.explorer.currentPath)
                );
                menu.close();
            }
        });
        rows.push({
            label: "Home",
            hint: "Ctrl+H",
            run: function() {
                menu.explorer.openPath(menu.explorer.homePath);
                menu.close();
            }
        });
        rows.push({
            label: "Refresh",
            hint: "Ctrl+R",
            run: function() {
                menu.explorer.refresh();
                menu.close();
            }
        });

        menu.actions = rows;
        place(px, py, rows.length);
    }

    // Sidebar folders get their own, shorter set: the pinned list can be
    // reordered, and Drives can be rescanned without leaving the sidebar.
    function showLink(px, py, targetPath, name, reorderable) {
        menu.index = -1;
        menu.path = targetPath;
        menu.isDir = true;

        const rows = [{
            label: reorderable ? "Open Folder" : "Open Drive",
            hint: "",
            run: function() {
                menu.explorer.openPath(targetPath);
                menu.close();
            }
        }, {
            label: "Copy Path",
            hint: "Ctrl+C",
            run: function() {
                Quickshell.clipboardText = targetPath;
                menu.close();
            }
        }, {
            label: "Copy Name",
            hint: "",
            run: function() {
                Quickshell.clipboardText = name;
                menu.close();
            }
        }];

        if (reorderable) {
            rows.push({
                label: "Compress…",
                hint: "",
                run: function() {
                    menu.explorer.compress(targetPath);
                    menu.close();
                }
            });
        }

        if (reorderable && menu.explorer.pinnedSection) {
            const from = menu.explorer.pinnedSection.indexOfPath(targetPath);
            if (from > 0) {
                rows.push({
                    label: "Move Up",
                    hint: "↑",
                    run: function() {
                        menu.explorer.pinnedSection.moveItem(from, from - 1);
                        menu.close();
                    }
                });
            }
            if (from >= 0
                && from < menu.explorer.pinnedSection.items.length - 1) {
                rows.push({
                    label: "Move Down",
                    hint: "↓",
                    run: function() {
                        menu.explorer.pinnedSection.moveItem(from, from + 1);
                        menu.close();
                    }
                });
            }
        } else {
            rows.push({
                label: "Refresh Drives",
                hint: "",
                run: function() {
                    menu.explorer.refresh();
                    menu.close();
                }
            });
            rows.push({
                label: "Home",
                hint: "Ctrl+H",
                run: function() {
                    menu.explorer.openPath(menu.explorer.homePath);
                    menu.close();
                }
            });
        }

        menu.actions = rows;
        place(px, py, rows.length);
    }
}
