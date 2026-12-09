// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Krystal Viewer's session registry and file-type router. Krystal Files asks this
// singleton whether a path is supported, then opens a new viewer window here.
// The shell instantiates the mode-specific window for every row in `sessions`.
pragma Singleton

import Quickshell
import QtQml.Models

Singleton {
    id: root

    readonly property alias sessions: sessionModel

    property int nextId: 0

    ListModel { id: sessionModel }

    function fileName(path) {
        const lower = String(path || "").toLowerCase().replace(/\\/g, "/");
        return lower.split("/").pop() || "";
    }

    function extension(path) {
        const name = root.fileName(path);
        const dot = name.lastIndexOf(".");
        return dot < 0 ? "" : name.slice(dot + 1);
    }

    function inList(value, list) {
        return list.indexOf(String(value || "")) >= 0;
    }

    // Media and text formats Quickshell can display without delegating to an
    // external application. Unknown types still go through xdg-open in Files.
    function kindFor(path) {
        const ext = root.extension(path);

        if (root.inList(ext, [
            "png", "jpg", "jpeg", "jpe", "jfif", "gif", "svg", "svgz",
            "webp", "bmp", "ico", "cur", "tif", "tiff", "ppm", "pgm",
            "pbm", "pnm", "xbm", "xpm", "tga", "mng", "wbmp"
        ])) return "image";

        // .ts is deliberately left to the text editor as TypeScript. MPEG
        // transport streams use the less ambiguous .m2ts/.mts/.m2t suffixes.
        if (root.inList(ext, [
            "mp4", "m4v", "mkv", "webm", "avi", "mov", "qt", "ogv", "ogg",
            "ogx", "mpg", "mpeg", "mpe", "m1v", "m2v", "m2ts", "mts", "m2t",
            "3gp", "3g2", "3gp2", "flv", "f4v", "wmv", "asf", "divx",
            "xvid", "rm", "rmvb", "vob", "mxf", "dv", "y4m"
        ])) return "video";

        // ogg can be either a video or an audio stream; QtMultimedia probes
        // the actual content, so either viewer mode works for it.
        if (root.inList(ext, [
            "mp3", "mp2", "mp1", "mpga", "m4a", "m4b", "m4r", "aac",
            "oga", "opus", "spx", "wav", "w64", "rf64", "flac", "alac",
            "ape", "mpc", "wv", "tta", "aif", "aiff", "au", "snd", "caf",
            "amr", "awb", "ac3", "eac3", "dts", "dsf", "dff", "mid",
            "midi", "weba", "wma"
        ])) return "audio";

        // Common extensionless text files are safe to open here; arbitrary
        // binaries without an extension are not.
        if (root.inList(root.fileName(path), [
            "makefile", "dockerfile", "justfile", "rakefile", "gemfile",
            "vagrantfile", "procfile", "brewfile", "podfile", "jarfile",
            "readme", "license", "copying", "authors", "news", "changelog",
            "meson.build", "build", "workspace"
        ])) return "text";

        if (root.inList(ext, [
            "txt", "text", "md", "markdown", "mdx", "rst", "adoc", "asciidoc",
            "org", "wiki", "tex", "sty", "cls", "bib", "diff", "patch",
            "log", "srt", "vtt", "po", "pot", "readme", "license",

            "json", "json5", "jsonc", "jsonl", "ndjson", "geojson", "har",
            "ipynb", "yaml", "yml", "toml", "ini", "cfg", "conf", "config",
            "cnf", "properties", "env", "dotenv", "csv", "tsv", "psv",
            "lock", "sum", "mod", "work",

            "desktop", "service", "socket", "timer", "target", "mount",
            "automount", "path", "slice", "scope", "rules", "link",
            "editorconfig", "gitattributes", "gitmodules", "gitignore",
            "dockerignore", "npmignore", "npmrc", "yarnrc", "pnpmfile",
            "babelrc", "eslintrc", "prettierrc", "stylelintrc",

            "html", "htm", "xhtml", "xml", "xsl", "xslt", "dtd",
            "css", "scss", "sass", "less", "styl",
            "js", "mjs", "cjs", "ts", "tsx", "jsx", "vue", "svelte",
            "astro", "elm", "purs", "qml",

            "py", "pyw", "sh", "bash", "zsh", "fish", "ksh", "csh",
            "rb", "pl", "pm", "php", "go", "rs", "java", "c", "h",
            "cpp", "hpp", "cc", "cxx", "c++", "hh", "hxx", "cs",
            "swift", "kt", "kts", "scala", "sc", "groovy", "gradle",
            "dart", "ex", "exs", "erl", "hrl", "clj", "cljs", "cljc",
            "edn", "hs", "lhs", "ml", "mli", "fs", "fsi", "vb", "vba",
            "ps1", "psm1", "psd1", "bat", "cmd", "vbs", "lua", "sql",
            "ddl", "dml", "nim", "zig", "v", "cr", "jl", "r", "rmd",
            "qmd", "m", "mm", "sol", "asm", "s", "cmake", "mk", "make",
            "ninja", "bazel", "bzl", "star", "tf", "tfvars", "hcl",
            "nix", "vim", "el", "lisp", "scm", "rkt", "awk", "sed",
            "graphql", "gql", "proto", "thrift", "capnp", "rego", "cue",
            "dhall", "jsonnet", "libsonnet", "kdl", "ron", "ncl", "pkl",
            "mmd", "mermaid"
        ])) return "text";

        return "";
    }

    function labelFor(kind) {
        switch (kind) {
        case "image": return "Image Viewer";
        case "video": return "Video Player";
        case "audio": return "Audio Player";
        default: return "Text Editor";
        }
    }

    function open(path, screen) {
        const kind = root.kindFor(path);
        return kind ? root.openSession(path, kind, screen) : false;
    }

    // The Start menu's Krystal Viewer shortcut opens an empty text session. It
    // uses the same session model as files handed over by Krystal Files.
    function openBlank(screen) {
        return root.openSession("", "text", screen);
    }

    function openSession(path, kind, screen) {
        const target = String(path || "");

        // Opening the same file again reuses the existing session instead of
        // stacking duplicate windows on top of each other. An empty path is the
        // untitled viewer, so it follows the same rule.
        for (let i = 0; i < sessionModel.count; i++) {
            if (sessionModel.get(i).path === target) return true;
        }

        const id = ++root.nextId;
        sessionModel.append({
            sessionId: id,
            path: target,
            kind: kind,
            screen: screen || (Quickshell.screens.length
                ? Quickshell.screens[0] : null)
        });
        console.log("[KrystalOS] viewer opened " + kind + " " + (target || "untitled"));
        return true;
    }

    function close(id) {
        for (let i = 0; i < sessionModel.count; i++) {
            if (sessionModel.get(i).sessionId === id) {
                sessionModel.remove(i);
                return;
            }
        }
    }
}
