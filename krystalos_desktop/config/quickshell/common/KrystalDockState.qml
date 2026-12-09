// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Which dock-owned overlay is open. Keeping this in one singleton lets the dock
// buttons, overlay windows and future keyboard shortcuts share one source of
// truth without referencing each other directly.
pragma Singleton

import Quickshell

Singleton {
    // none | start | search | dashboard
    property string menu: "none"
    property string previousMenu: "none"
    // True while a dock application context menu is open. The full-screen
    // catcher listens to this so a click anywhere dismisses the menu.
    property bool dockContextOpen: false
    // "" | calendar | actions | tray
    property string panelPopup: ""
    // Bumped when Super+S opens Search. The search view uses it to ignore the
    // shortcut's own S, which can otherwise land in the freshly focused field.
    property int searchShortcutToken: 0

    // A keystroke typed on Start is handed to Search through this token so the
    // first character is not lost while the two views slide horizontally.
    property string pendingSearchText: ""
    property int pendingSearchToken: 0

    function setMenu(name) {
        if (menu === name) return;
        previousMenu = menu;
        menu = name;
    }

    function open(name) { setMenu(name); }

    function toggle(name) {
        setMenu(menu === name ? "none" : name);
    }

    function close() { setMenu("none"); }
    function closeDockContext() { dockContextOpen = false; }
    function openPanelPopup(name) { panelPopup = name; }
    function closePanelPopup() { panelPopup = ""; }
    function togglePanelPopup(name) {
        panelPopup = panelPopup === name ? "" : name;
    }

    function beginSearch(text) {
        pendingSearchText = String(text || "");
        pendingSearchToken++;
        setMenu("search");
    }

    function consumeSearchText() {
        pendingSearchText = "";
    }

    function isOpen(name) { return menu === name; }
    function isFlyout(name) { return name === "start" || name === "search"; }

    function toggleOrOpen(name) {
        // For keyboard shortcuts: open if closed/different, close if same.
        toggle(name);
    }
}
