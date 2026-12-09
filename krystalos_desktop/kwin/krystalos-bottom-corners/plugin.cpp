// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// KWin effect that rounds only the bottom corners of foreign application
// windows. KWin 6 already knows how to clip a whole frame to four independent
// corner radii, so use that instead of rewriting the scene shader. The KrystalOS
// title bar draws its own rounded upper corners; the window frame only needs
// its two lower corners curved.

#include <QElapsedTimer>
#include <QSet>

#include <cstdio>
#include <memory>

#include <effect/effect.h>
#include <effect/effecthandler.h>
#include <effect/effectwindow.h>
#include <input.h>
#include <input_event.h>
#include <input_event_spy.h>
#include <window.h>

namespace KrystalOS
{
// KWin's script shortcut API does not deliver Meta-based combinations
// reliably in a bare session, and it cannot register a modifier-only shortcut
// such as Meta at all. Observe the real key stream instead and report the
// KrystalOS shortcuts through the same log bridge Quickshell already tails.
//
// A single Meta tap opens Start. Tapping Meta twice quickly opens Dashboard;
// the first tap already opened Start, so the second switches menus instead of
// leaving two overlays open.
class MetaTapSpy final : public KWin::InputEventSpy
{
public:
    void keyboardKey(KWin::KeyboardKeyEvent *event) override
    {
        if (!event) {
            return;
        }

        if (event->key == Qt::Key_Meta) {
            if (event->state == KWin::KeyboardKeyState::Pressed) {
                m_metaDown = true;
                m_used = false;
            } else if (event->state == KWin::KeyboardKeyState::Released) {
                const bool tapped = m_metaDown && !m_used;
                m_metaDown = false;
                m_used = false;
                if (tapped) {
                    handleMetaTap();
                }
            }
            return;
        }

        if (m_metaDown && event->state == KWin::KeyboardKeyState::Pressed) {
            const auto mods = event->modifiers;
            const bool plainMeta = !(mods & (Qt::ControlModifier
                                             | Qt::AltModifier
                                             | Qt::ShiftModifier));
            if (plainMeta && event->key == Qt::Key_S) {
                useMeta();
                emitShortcut("search");
                return;
            }
        }

        if (m_metaDown && event->state != KWin::KeyboardKeyState::Released) {
            useMeta();
        }
    }

    void pointerButton(KWin::PointerButtonEvent *event) override
    {
        if (m_metaDown && event && event->state == KWin::PointerButtonState::Pressed) {
            useMeta();
        }
    }

private:
    static constexpr int doubleTapMs = 350;

    void useMeta()
    {
        m_used = true;
        // A Meta combo is not part of a double tap, so the next lone tap
        // starts a fresh pair.
        m_lastTap.invalidate();
    }

    void handleMetaTap()
    {
        const bool doubleTap = m_lastTap.isValid()
            && m_lastTap.elapsed() <= doubleTapMs;
        if (doubleTap) {
            m_lastTap.invalidate();
            emitShortcut("dashboard");
            return;
        }
        m_lastTap.start();
        emitShortcut("start");
    }

    static void emitShortcut(const char *name)
    {
        std::fprintf(stderr, "OFKEY {\"name\":\"%s\"}\n", name);
        std::fflush(stderr);
    }

    bool m_metaDown = false;
    bool m_used = false;
    QElapsedTimer m_lastTap;
};

class BottomCornersEffect final : public KWin::Effect
{
    Q_OBJECT

public:
    BottomCornersEffect()
        : m_metaSpy(std::make_unique<MetaTapSpy>())
    {
        if (KWin::input()) {
            KWin::input()->installInputEventSpy(m_metaSpy.get());
            std::fprintf(stderr, "KRYSTALOS meta tap spy installed\n");
            std::fflush(stderr);
        } else {
            std::fprintf(stderr, "KRYSTALOS meta tap spy: input() unavailable\n");
            std::fflush(stderr);
        }

        connect(KWin::effects, &KWin::EffectsHandler::windowAdded,
                this, &BottomCornersEffect::windowAdded);
        connect(KWin::effects, &KWin::EffectsHandler::windowDeleted,
                this, &BottomCornersEffect::windowDeleted);

        const auto windows = KWin::effects->stackingOrder();
        for (KWin::EffectWindow *window : windows) {
            windowAdded(window);
        }
    }

    ~BottomCornersEffect() override
    {
        if (KWin::input()) {
            KWin::input()->uninstallInputEventSpy(m_metaSpy.get());
        }
        // An unloaded effect must not leave its window shape behind.
        for (KWin::EffectWindow *window : m_rounded) {
            if (!window || !window->window()) {
                continue;
            }
            m_applying.insert(window);
            window->window()->setBorderRadius(KWin::BorderRadius());
            m_applying.remove(window);
        }
    }

private Q_SLOTS:
    void windowAdded(KWin::EffectWindow *window)
    {
        if (!window) {
            return;
        }

        // The internal Window may not exist yet when the effect is loaded, so
        // reapply on every state change that can create or override the radius.
        connect(window, &KWin::EffectWindow::windowMaximizedStateChanged,
                this, [this](KWin::EffectWindow *w, bool, bool) { apply(w); });
        connect(window, &KWin::EffectWindow::windowFullScreenChanged,
                this, [this](KWin::EffectWindow *w) { apply(w); });
        connect(window, &KWin::EffectWindow::windowDecorationChanged,
                this, [this](KWin::EffectWindow *w) { apply(w); });
        connect(window, &KWin::EffectWindow::windowFrameGeometryChanged,
                this, [this](KWin::EffectWindow *w, const KWin::RectF &) { apply(w); });

        if (KWin::Window *internal = window->window()) {
            connect(internal, &KWin::Window::borderRadiusChanged,
                    this, [this, window]() { apply(window); });
        }
        apply(window);
    }

    void windowDeleted(KWin::EffectWindow *window)
    {
        m_applying.remove(window);
        m_rounded.remove(window);
    }

    void apply(KWin::EffectWindow *window)
    {
        KWin::Window *internal = window ? window->window() : nullptr;
        if (!internal || m_applying.contains(window)) {
            return;
        }

        const auto geometry = window->frameGeometry();
        const bool round = window->isNormalWindow() && window->isManaged()
            && window->hasDecoration() && !window->isFullScreen()
            && internal->maximizeMode() == KWin::MaximizeRestore
            && geometry.width() > cornerRadius * 2
            && geometry.height() > cornerRadius * 2;

        const KWin::BorderRadius wanted = round
            ? KWin::BorderRadius(0, 0, cornerRadius, cornerRadius)
            : KWin::BorderRadius();
        if (internal->borderRadius() == wanted) {
            return;
        }

        // setBorderRadius() emits borderRadiusChanged; suppress our own signal
        // handler while writing so we never recurse.
        m_applying.insert(window);
        internal->setBorderRadius(wanted);
        m_applying.remove(window);

        if (round) {
            m_rounded.insert(window);
        } else {
            m_rounded.remove(window);
        }
    }

private:
    static constexpr qreal cornerRadius = 12;
    QSet<KWin::EffectWindow *> m_applying;
    QSet<KWin::EffectWindow *> m_rounded;
    std::unique_ptr<MetaTapSpy> m_metaSpy;
};

KWIN_EFFECT_FACTORY_SUPPORTED(BottomCornersEffect, "metadata.json", return true;)
} // namespace KrystalOS

#include "plugin.moc"
