// Turns settings.json into configuration for the window manager, GTK apps and the terminal.
#include "config.h"
#include <QColor>
#include <QDir>
#include <QFile>
#include <QProcess>
#include <QRegularExpression>
#include <QSaveFile>
#include <QTextStream>

static bool put(const QString &rel, const QString &text)
{
    QString p = QDir::homePath() + "/" + rel;
    QDir().mkpath(QFileInfo(p).path());
    QFile old(p);
    if (old.open(QFile::ReadOnly) && old.readAll() == text.toUtf8()) return false;
    // Written in place: Wayfire watches this very file and reloads when it changes.
    QFile f(p);
    if (f.open(QFile::WriteOnly | QFile::Truncate)) f.write(text.toUtf8());
    return true;
}
static QString hex(const QString &c, const char *a = "ff") { return QColor(c).name() + a; }
static QString gs(double v) { return QString::number(v, 'f', 3); }

int applySettings(const QVariantMap &c)
{
    const bool dark = c["dark"].toBool(), lite = c["lite"].toBool(), still = c["reduceMotion"].toBool();
    const QString accent = c["accent"].toString();
    const double speed = qBound(0.3, c["animSpeed"].toDouble(), 3.0);
    auto ms = [&](double base) { return QString::number(int(base / speed)) + "ms"; };
    const bool blur = c["glass"].toBool() && !lite, wobbly = c["wobbly"].toBool() && !lite && !still;
    const bool right = c["buttonsSide"].toString() == "right";
    const QString look = c["buttonsStyle"].toString(), font = c["font"].toString().isEmpty() ? "Inter" : c["font"].toString().remove(QRegularExpression("[^\\w .-]")), sh = c["shadow"].toString();
    const int corner = qBound(0, c["corners"].toInt(), 24), cursor = qBound(16, c["cursorSize"].toInt(), 96);
    QString kb = c["kbLayout"].toString();
    if (kb.isEmpty()) {
        QFile f("/etc/default/keyboard");
        if (f.open(QFile::ReadOnly)) for (const auto &l : QString::fromUtf8(f.readAll()).split('\n')) if (l.startsWith("XKBLAYOUT=")) kb = l.mid(10).remove('"');
        if (kb.isEmpty()) kb = "us";
    }
    // Keyboards without Latin letters keep English beside them, or passwords and addresses couldn't be typed
    QStringList kopt; static const QStringList other = QString("af am ara bd bg brai bt by eg et ge gn gr il in iq ir kg kh kz la lk ma mk mm mn mv np pk rs ru sy th tj ua").split(' ');
    if (other.contains(kb)) kb = "us," + kb;
    if (kb.contains(',')) kopt << "grp:alt_shift_toggle";
    if (const QString k = c["composeKey"].toString(); k == "ralt" || k == "caps" || k == "menu" || k == "rctrl") kopt << "compose:" + k;
    QString plugins = "alpha animate-placeholder autostart command extra-gestures fast-switcher foreign-toplevel gtk-shell grid idle ipc ipc-rules move preserve-output resize scale session-lock shortcuts-inhibit vswipe vswitch wayfire-shell window-rules wm-actions workarounds-placeholder wsets xdg-activation zoom nexos-decor";
    plugins.replace("animate-placeholder ", "").replace("workarounds-placeholder ", "").replace("alpha ", "");
    if (blur) plugins += " blur";
    if (wobbly) plugins += " wobbly";
    if (!still) plugins += " nexos-anim";

    QString s;
    QTextStream o(&s);
    o << "# Written by Nexos Settings. Put your own additions in ~/.config/nexos/wayfire-extra.ini\n"
      << "[core]\nplugins = " << plugins << "\nvwidth = 3\nvheight = 1\npreferred_decoration_mode = server\nclose_top_view = <super> KEY_Q | <alt> KEY_F4\nxwayland = lazy\nfocus_button_with_modifiers = false\nbackground_color = \\#0a1020ff\ntransaction_timeout = 200\n\n"
      << "[input]\nxkb_layout = " << kb << "\nxkb_options = " << kopt.join(',') << "\nkb_repeat_delay = " << (qgetenv("NEXOS_SOFT") == "1" ? 900 : 450) << "\nkb_repeat_rate = 30\nnatural_scroll = " << (c["naturalScroll"].toBool() ? "true" : "false") << "\ntap_to_click = " << (c["tapToClick"].toBool() ? "true" : "false")
      << "\nmouse_natural_scroll = " << (c["mouseNatural"].toBool() ? "true" : "false") << "\nmouse_cursor_speed = " << gs(c["pointerSpeed"].toDouble()) << "\ntouchpad_cursor_speed = " << gs(c["pointerSpeed"].toDouble()) << "\ncursor_theme = Nexos\ncursor_size = " << cursor << "\n\n"
      << "[command]\n";
    struct B { const char *id, *key, *cmd; } binds[] = {
        {"search", "<super> KEY_SPACE", "nexos msg search"}, {"launcher", "<super> KEY_A", "nexos msg launcher"}, {"launcher2", "KEY_F4", "nexos msg launcher"}, {"control", "<super> KEY_C | <super> <shift> KEY_C", "nexos msg control"},
        {"terminal", "<super> KEY_T", "nexos launch foot"}, {"files", "<super> KEY_E", "nexos launch thunar"}, {"settings", "<super> KEY_COMMA", "nexos settings"}, {"lock", "<super> KEY_L", "nexos msg lock"},
        {"shot", "<super> <shift> KEY_3 | KEY_SYSRQ", "nexos-screenshot full"}, {"area", "<super> <shift> KEY_4", "nexos-screenshot area"}, {"quit", "<ctrl> <shift> KEY_ESC | <super> <alt> KEY_ESC", "nexos monitor"}, {"power", "KEY_POWER", "nexos msg power"}, {"nesu", "<super> KEY_N", "nexos msg nesu"},
        {"shotbar", "<super> <shift> KEY_5", "nexos msg shotbar"}, {"shottext", "<super> <shift> KEY_6", "nexos-screenshot text"}, {"clips", "<super> KEY_V", "nexos msg clips"}, {"emoji", "<super> KEY_DOT", "nexos msg emoji"}, {"game", "<super> KEY_G", "nexos msg game"},
    };
    for (auto &b : binds) o << "binding_" << b.id << " = " << b.key << "\ncommand_" << b.id << " = " << b.cmd << "\n";
    struct R { const char *id, *key, *cmd; } reps[] = {{"volup", "KEY_VOLUMEUP", "nexos msg volume-up"}, {"voldn", "KEY_VOLUMEDOWN", "nexos msg volume-down"}, {"brup", "KEY_BRIGHTNESSUP", "nexos msg brightness-up"}, {"brdn", "KEY_BRIGHTNESSDOWN", "nexos msg brightness-down"}};
    for (auto &b : reps) o << "repeatable_binding_" << b.id << " = " << b.key << "\ncommand_" << b.id << " = " << b.cmd << "\n";
    o << "binding_mute = KEY_MUTE\ncommand_mute = nexos msg volume-mute\nbinding_play = KEY_PLAYPAUSE\ncommand_play = playerctl play-pause\nbinding_next = KEY_NEXTSONG\ncommand_next = playerctl next\nbinding_prev = KEY_PREVIOUSSONG\ncommand_prev = playerctl previous\n\n"
      << "[nexos-decor]\nfont = " << font << " SemiBold 10\ntitle_height = " << (c["slimTitles"].toBool() ? 26 : 32) << "\ncorner_radius = " << corner << "\nshadow_radius = " << (lite || sh == "none" ? 0 : sh == "strong" ? 46 : 34) << "\nshadow_alpha = " << gs((dark ? .60 : .40) * (sh == "strong" ? 1.3 : 1)) << "\nbuttons_right = " << (right ? "true" : "false") << "\nbuttons_style = " << look << "\n"
      << "active_color = " << (dark ? "\\#2b2e38ff" : "\\#f1f3f7ff") << "\ninactive_color = " << (dark ? "\\#23252dff" : "\\#fafbfcff") << "\ntext_color = " << (dark ? "\\#eef1f7ff" : "\\#262a33ff")
      << "\nline_color = " << (dark ? "\\#00000050" : "\\#00000014") << "\nedge_color = " << (dark ? "\\#ffffff24" : "\\#00000024") << "\nround_views = type equals \"toplevel\"\nignore_views = app_id contains \"org.nexos.\"\n\n"
      << "[nexos-anim]\nopen_animation = " << c["animOpen"].toString() << "\nclose_animation = " << c["animClose"].toString() << "\nminimize_animation = " << c["animMinimize"].toString() << "\neffect_speed = " << gs(speed)
      << "\nduration = " << ms(c["animOpen"].toString() == "fire" ? 620 : 380) << " linear\nfade_duration = " << ms(200) << " linear\nfade_enabled_for = none\nminimize_duration = " << ms(520) << " linear\nstartup_duration = 1ms linear\nfire_particles = " << (lite ? 500 : 1600)
      << "\nfire_particle_size = 14.0\nfire_color = " << "\\" + hex(accent) << "\nenabled_for = (type equals \"toplevel\" & !(app_id contains \"swaylock\")) | (type equals \"x-or\" & focusable equals true)\n\n"
      << "[scale]\ntoggle = <super> KEY_TAB | KEY_F3 | pinch in 3\nduration = " << ms(320) << " circle\nspacing = 44\nouter_margin = 30\ninactive_alpha = 0.92\ntitle_overlay = mouse\ntitle_font_size = 13\nbg_color = \\#141824d0\ntext_color = \\#ffffffff\nmiddle_click_close = true\n\n"
      << "[fast-switcher]\nactivate = <alt> KEY_TAB\nactivate_backward = <alt> <shift> KEY_TAB\ninactive_alpha = 0.55\n\n"
      << "[blur]\nmethod = kawase\nkawase_iterations = 3\nkawase_offset = 3.6\nkawase_degrade = 3\nsaturation = 1.5\nblur_by_default = app_id contains \"nexos-glass\"\n\n"
      << "[wobbly]\nfriction = 3.2\nspring_k = 9.0\n\n"
      << "[grid]\nduration = " << ms(240) << " circle\ntype = crossfade\nslot_l = <super> KEY_LEFT\nslot_r = <super> KEY_RIGHT\nslot_c = <super> KEY_UP\nrestore = <super> KEY_DOWN\n\n"
      << "[move]\nactivate = <super> BTN_LEFT\nenable_snap = true\nsnap_threshold = 8\nquarter_snap_threshold = 40\njoin_views = false\n\n[resize]\nactivate = <super> BTN_RIGHT\n\n"
      << "[wm-actions]\ntoggle_fullscreen = <super> KEY_F\nminimize = <super> KEY_M\ntoggle_showdesktop = <super> KEY_D | KEY_F11\n\n"
      << "[vswitch]\nduration = " << ms(300) << " circle\nbinding_left = <ctrl> <super> KEY_LEFT\nbinding_right = <ctrl> <super> KEY_RIGHT\nwith_win_left = <ctrl> <super> <shift> KEY_LEFT\nwith_win_right = <ctrl> <super> <shift> KEY_RIGHT\n\n[vswipe]\nfingers = 3\nenable_vertical = false\nduration = " << ms(260) << " circle\n\n"
      << "[zoom]\nmodifier = <super>\nsmoothing_duration = 200ms circle\n\n[idle]\ntoggle = none\nscreensaver_timeout = -1\ndpms_timeout = " << (c["screenOffAfter"].toInt() > 0 && !QFile::exists("/run/live/medium") ? c["screenOffAfter"].toInt() * 60 : -1) << "\ndisable_on_fullscreen = true\n\n"
      << "[autostart]\nautostart_wf_shell = false\nnexos = nexos-session-start\n\n[xdg-activation]\ncheck_surface = false\n\n";
    const auto disp = c["displays"].toMap();
    for (auto it = disp.begin(); it != disp.end(); ++it) {
        auto d = it.value().toMap();
        o << "[output:" << it.key() << "]\nmode = " << d.value("mode", "auto").toString() << "\nscale = " << gs(d.value("scale", 1.0).toDouble()) << "\ntransform = " << d.value("transform", "normal").toString() << "\n\n";
    }
    for (const auto &m : qEnvironmentVariable("NEXOS_MODES").split(' ', Qt::SkipEmptyParts))
        if (!disp.contains(m.section('=', 0, 0))) o << "[output:" << m.section('=', 0, 0) << "]\nmode = " << m.section('=', 1) << "\n\n";
    QFile extra(QDir::homePath() + "/.config/nexos/wayfire-extra.ini");
    if (extra.open(QFile::ReadOnly)) o << QString::fromUtf8(extra.readAll());
    o.flush();
    put(".config/wayfire.ini", s);

    // GTK apps
    const QString theme = dark ? "Nexos-Dark" : "Nexos";
    const QString css = QString("@define-color accent_bg_color %1;\n@define-color accent_color %1;\n@define-color theme_selected_bg_color %1;\n@define-color nexos_accent %1;\n").arg(accent);
    const QString layout = right ? ":minimize,maximize,close" : "close,minimize,maximize:";
    // Window buttons other than the colored ones
    QString btn;
    if (look != "color") {
        const QString any = "headerbar button.titlebutton%1, .titlebar button.titlebutton%1, .titlebar headerbar button.titlebutton%1", fg = dark ? "#eef1f7" : "#262a33";
        for (const char *k : {".close", ".minimize", ".maximize"}) btn += any.arg(QString(k)) + ", " + any.arg(QString(k) + ":hover") + (look == "gray" ? QString(" { background: radial-gradient(circle closest-side at center, %1 92%, transparent) center/13px 13px no-repeat; }\n").arg(dark ? "#7d828e" : "#a9adb6") : QString(" { background: none; }\n"));
        if (look == "symbols") btn += any.arg(" image") + QString(" { color: %1; -gtk-icon-transform: scale(.8); }\n").arg(fg) + any.arg(":hover") + QString(" { background: alpha(%1, .12); }\n").arg(fg);
    }
    put(".config/gtk-4.0/gtk.css", css + "@import url(\"file:///usr/share/themes/" + theme + "/gtk-4.0/gtk.css\");\n");
    put(".config/gtk-3.0/gtk.css", css + btn);
    const QString ini = QString("[Settings]\ngtk-theme-name=%1\ngtk-icon-theme-name=Nexos\ngtk-font-name=%4 10.5\ngtk-cursor-theme-name=Nexos\ngtk-cursor-theme-size=%5\ngtk-decoration-layout=%3\ngtk-application-prefer-dark-theme=%2\n").arg(theme).arg(dark ? 1 : 0).arg(layout, font).arg(cursor);
    put(".config/gtk-3.0/settings.ini", ini);
    put(".config/gtk-4.0/settings.ini", ini);
    auto gset = [](const char *k, const QString &v) { QProcess::execute("gsettings", {"set", "org.gnome.desktop.interface", k, v}); };
    if (!qEnvironmentVariableIsEmpty("DBUS_SESSION_BUS_ADDRESS")) {
        gset("color-scheme", dark ? "prefer-dark" : "default");
        gset("gtk-theme", theme);
        gset("icon-theme", "Nexos");
        gset("cursor-theme", "Nexos");
        gset("font-name", font + " 10.5");
        gset("cursor-size", QString::number(cursor));
        gset("monospace-font-name", "JetBrains Mono 10.5");
        QProcess::execute("gsettings", {"set", "org.gnome.desktop.wm.preferences", "button-layout", layout});
    }
    // Terminal
    put(".config/foot/foot.ini", QString("font=JetBrains Mono:size=10.5\npad=14x10\ntitle=Terminal\ninitial-window-size-pixels=860x520\n[cursor]\nstyle=beam\nblink=yes\n[csd]\npreferred=server\n[colors]\nalpha=%1\nbackground=%2\nforeground=%3\nregular0=%4\nregular1=ff6b6b\nregular2=2fbf8f\nregular3=e0a530\nregular4=4c8dff\nregular5=b07cff\nregular6=22b8cf\nregular7=%5\nbright0=7a8296\nbright1=ff8787\nbright2=5cf2c8\nbright3=ffcf5c\nbright4=78aaff\nbright5=c9a2ff\nbright6=5fe0f0\nbright7=%6\n")
        .arg(lite ? "1.0" : "0.97", dark ? "161922" : "fcfcfe", dark ? "e6eaf4" : "23262f", dark ? "2a2e3a" : "23262f", dark ? "d5daea" : "5b6275", dark ? "ffffff" : "3a3f4d"));
    // Fallback window manager (labwc), used when 3D graphics are not available
    QString rc = QString(R"(<?xml version="1.0"?>
<labwc_config><core><decoration>server</decoration><gap>0</gap></core><theme><name>%1</name><titlebar><layout>%2</layout><showTitle>yes</showTitle></titlebar><cornerRadius>%3</cornerRadius><font name="%4" size="10" weight="bold"/></theme>
<windowRules><windowRule identifier="org.nexos.*" serverDecoration="no"/></windowRules>
<keyboard><default/>
<keybind key="W-space"><action name="Execute" command="nexos msg search"/></keybind><keybind key="W-S-5"><action name="Execute" command="nexos msg shotbar"/></keybind><keybind key="W-v"><action name="Execute" command="nexos msg clips"/></keybind><keybind key="W-period"><action name="Execute" command="nexos msg emoji"/></keybind><keybind key="W-n"><action name="Execute" command="nexos msg nesu"/></keybind><keybind key="W-g"><action name="Execute" command="nexos msg game"/></keybind><keybind key="W-a"><action name="Execute" command="nexos msg launcher"/></keybind><keybind key="W-q"><action name="Close"/></keybind><keybind key="W-m"><action name="Iconify"/></keybind><keybind key="W-t"><action name="Execute" command="nexos launch foot"/></keybind><keybind key="W-l"><action name="Execute" command="nexos msg lock"/></keybind><keybind key="C-S-Escape"><action name="Execute" command="nexos monitor"/></keybind><keybind key="A-Tab"><action name="NextWindow"/></keybind>
</keyboard><mouse><default/></mouse></labwc_config>
)");
    const bool changed = put(".config/labwc/rc.xml", rc.arg(theme, right ? ":iconify,max,close" : "close,iconify,max:", QString::number(qMin(corner, 14)), font));
    put(".config/labwc/environment", "XKB_DEFAULT_LAYOUT=" + kb + "\nXCURSOR_THEME=Nexos\nXCURSOR_SIZE=" + QString::number(cursor) + "\n");
    put(".config/labwc/autostart", "nexos-session-start &\n");
    if (changed && !qEnvironmentVariableIsEmpty("NEXOS_FALLBACK")) QProcess::startDetached("labwc", {"--reconfigure"});
    return 0;
}
