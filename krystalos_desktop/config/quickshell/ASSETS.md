# KrystalOS default artwork

SPDX-License-Identifier: GPL-2.0-only  
Copyright (C) 2026 vxperson and mohamadaltailouny-ux

The PNG logos in `icons/` and the JPEG wallpapers in `wallpapers/` are the
default KrystalOS artwork. `krystaloslogo.png` is the Start button icon. The bundled
logos are alpha-trimmed to square canvases so they fill icon boxes instead of
rendering small inside padded source images. All views read them through
`common/KrystalIcons.qml`, so a future Settings app can replace them without
editing QML; replacement logos are cropped to the icon box as well.
