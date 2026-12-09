// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Shared reference to the visible panel bar item. Popup windows anchor to it so
// they stay attached to the bar regardless of which screen it is on.
pragma Singleton

import Quickshell

Singleton {
    property var barItem: null
    property var barWindow: null
}
