// nexos <mode>: every part of the Nexos desktop lives in this one small program.
#include "apps.h"
#include "clips.h"
#include "guard.h"
#include "pad.h"
#include "chars.h"
#include "vulkan.h"
#include "paper.h"
#include "reader.h"
#include "stage.h"
#include "config.h"
#include "greetd.h"
#include "icons.h"
#include "notifs.h"
#include "paint.h"
#include "phone.h"
#include "camera.h"
#include "keep.h"
#include "memo.h"
#include "saver.h"
#include "sketch.h"
#include "vault.h"
#include "sys.h"
#include "tasks.h"
#include "voice.h"
#include "windows.h"
#include <QCommandLineParser>
#include <QDir>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QIcon>
#include <QImage>
#include <QPainter>
#include <QSaveFile>
#include <QLocalServer>
#include <QNetworkProxyFactory>
#include <QLocalSocket>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <cstdio>
#include <dlfcn.h>
#include <pwd.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

static std::string sockPath(const std::string &mode)
{
    const char *r = getenv("XDG_RUNTIME_DIR");
    return std::string(r ? r : "/tmp") + "/nexos-" + mode + ".sock";
}
static bool sendTo(const std::string &mode, const std::string &msg)
{
    int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    sockaddr_un a{};
    a.sun_family = AF_UNIX;
    snprintf(a.sun_path, sizeof a.sun_path, "%s", sockPath(mode).c_str());
    bool ok = connect(fd, reinterpret_cast<sockaddr *>(&a), sizeof a) == 0 && write(fd, msg.data(), msg.size()) == ssize_t(msg.size());
    close(fd);
    return ok;
}
// Prints the graphics driver in use. "llvmpipe" means the processor is drawing everything.
static int probeGl()
{
    void *h = dlopen("libEGL.so.1", RTLD_NOW), *g = dlopen("libGLESv2.so.2", RTLD_NOW);
    if (!h || !g) { puts("none"); return 1; }
    auto gd = (void *(*)(void *))dlsym(h, "eglGetDisplay"); auto in = (unsigned (*)(void *, int *, int *))dlsym(h, "eglInitialize");
    auto ba = (unsigned (*)(unsigned))dlsym(h, "eglBindAPI"); auto cc = (unsigned (*)(void *, const int *, void **, int, int *))dlsym(h, "eglChooseConfig");
    auto ct = (void *(*)(void *, void *, void *, const int *))dlsym(h, "eglCreateContext"); auto mc = (unsigned (*)(void *, void *, void *, void *))dlsym(h, "eglMakeCurrent");
    auto gs = (const char *(*)(unsigned))dlsym(g, "glGetString");
    setenv("EGL_PLATFORM", "surfaceless", 1);
    void *d = gd(nullptr); int a, b;
    if (!d || !in(d, &a, &b)) { puts("none"); return 1; }
    ba(0x30A0); const int ca[] = {0x3040, 4, 0x3038}; void *cfg = nullptr; int n = 0; cc(d, ca, &cfg, 1, &n);
    const int xa[] = {0x3098, 2, 0x3038}; void *c = ct(d, n ? cfg : nullptr, nullptr, xa);
    if (!c || !mc(d, nullptr, nullptr, c)) { puts("none"); return 1; }
    const char *r = gs(0x1F01); puts(r ? r : "none");
    return 0;
}

// The picture behind the lock screen: the wallpaper, dimmed, with who is signed in and what to do.   nexos lockimage <in> <out> <width> <height> <scale>
static int lockImage(int argc, char **argv)
{
    if (argc < 7) return 2;
    qputenv("QT_QPA_PLATFORM", "offscreen");
    QGuiApplication g(argc, argv);
    const int w = atoi(argv[4]), h = atoi(argv[5]);
    const double s = qMax(1.0, atof(argv[6]));
    if (w < 1 || h < 1) return 1;
    QImage in = wallpaperImage(QString::fromLocal8Bit(argv[2]), w, h);
    if (in.isNull()) return 1;
    in = in.scaled(w, h, Qt::KeepAspectRatioByExpanding, Qt::SmoothTransformation);
    in = in.copy((in.width() - w) / 2, (in.height() - h) / 2, w, h).convertToFormat(QImage::Format_RGB32);
    QPainter p(&in);
    p.setRenderHints(QPainter::Antialiasing | QPainter::TextAntialiasing);
    p.fillRect(in.rect(), QColor(10, 16, 32, 92));
    QString name;
    if (auto *u = getpwuid(getuid())) { name = QString::fromLocal8Bit(u->pw_gecos).section(',', 0, 0).trimmed(); if (name.isEmpty()) name = u->pw_name; }
    auto line = [&](const QString &t, double y, double px, QFont::Weight wt, int alpha) {
        QFont f("Inter"); f.setPixelSize(int(px * s)); f.setWeight(wt); p.setFont(f);
        const QRectF r(0, h / 2.0 + y * s, w, px * s * 1.5);
        p.setPen(QColor(0, 0, 0, 110)); p.drawText(r.translated(0, 1.5 * s), Qt::AlignCenter, t);
        p.setPen(QColor(255, 255, 255, alpha)); p.drawText(r, Qt::AlignCenter, t);
    };
    line(name, -164, 30, QFont::DemiBold, 255);
    line("Type your password, then press Enter", 112, 15, QFont::Medium, 225);
    p.end();
    QSaveFile o(QString::fromLocal8Bit(argv[3]));
    return o.open(QFile::WriteOnly) && in.save(&o, "JPG", 90) && o.commit() ? 0 : 1;
}

int main(int argc, char **argv)
{
    std::string mode = argc > 1 ? argv[1] : "shell";
    std::string rest;
    for (int i = 2; i < argc; i++) rest += (i > 2 ? "\n" : "") + std::string(argv[i]);
    if (mode == "--version") { puts("Nexos " NEXOS_VERSION); return 0; }
    cleanEnv(); // remember the surroundings as they were, for the programs we start
    qputenv("QT_NO_XDG_DESKTOP_PORTAL", "1"); // Nexos never asks the portals for anything, so don't wake them up
    qunsetenv("QT_QPA_PLATFORMTHEME");
    if (mode == "msg") return sendTo("shell", rest) ? 0 : 1;
    if (mode == "probe-gl") return probeGl();
    if (mode == "lockimage") return lockImage(argc, argv);
    if (mode == "read-out") { QCoreApplication c(argc, argv); return argc > 2 ? Reader::print(QString::fromLocal8Bit(argv[2]), argc > 3 ? argv[3] : "eng") : 1; }   // the text in a picture
    if (mode == "to-pdf") return toPdf(argc, argv);
    if (mode == "probe-vk") return probeVk();
    if (mode == "clip") return runClip(argc, argv);
    if (mode == "rects") return runRects();
    if (mode == "guard") return runGuard(argc, argv);
    if (mode == "voice") return runVoice(argc, argv);
    if (mode == "phone-link") return runPhoneLink(argc, argv);
    const bool app = mode != "shell" && mode != "greeter" && mode != "apply" && mode != "launch" && mode != "autostart";
    if (app && mode != "open" && mode != "preview" && mode != "play" && sendTo(mode, rest.empty() ? "raise" : rest)) return 0;

    qputenv("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1");
    qputenv("QT_QUICK_CONTROLS_STYLE", "Basic");
    // A frame later than 0.1 s makes Qt think the window was hidden and draw all of it again. On a slow screen that never ends.
    if (qEnvironmentVariableIsEmpty("QT_WAYLAND_FRAME_CALLBACK_TIMEOUT")) qputenv("QT_WAYLAND_FRAME_CALLBACK_TIMEOUT", "3000");
    // Apps are plain windows: the processor draws them at once, with a third of the memory. The desktop itself uses the graphics card when there is one.
    const bool soft = qgetenv("NEXOS_SOFT") == "1" || !qEnvironmentVariableIsEmpty("NEXOS_FALLBACK");
    if ((mode != "shell" || soft) && qgetenv("NEXOS_RENDER") != "gpu") {
        QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
        qputenv("QSG_USE_SIMPLE_ANIMATION_DRIVER", "1"); // time-based, so slow computers skip frames instead of playing in slow motion
    }
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) qputenv("QT_QPA_PLATFORM", mode == "apply" || mode == "launch" || mode == "autostart" ? "offscreen" : "wayland");
    if (mode == "launch") { QCoreApplication c(argc, argv); Apps a; if (argc < 3) return 1; if (!sendTo("shell", "launch\n" + rest)) a.launch(argv[2]); return 0; }
    if (mode == "autostart") { QCoreApplication c(argc, argv); Apps().runStartup(); return 0; }
    if (mode == "apply") {
        QCoreApplication c(argc, argv); Config cfg;
        if (rest.rfind("auto-lite=", 0) == 0 && cfg.value("liteAuto").toBool()) cfg.set("lite", rest == "auto-lite=1");
        return applySettings(cfg.all());
    }

    QQuickWindow::setDefaultAlphaBuffer(true);
    QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering);
    QGuiApplication g(argc, argv);
    g.setApplicationName("nexos-" + QString::fromStdString(mode));
    g.setDesktopFileName(mode == "shell" || mode == "greeter" ? "nexos-shell" : mode == "play" && argc > 4 ? "nexos.app." + QString::fromUtf8(argv[4]) : "org.nexos." + QString::fromStdString(mode));
    g.setQuitOnLastWindowClosed(app);
    QIcon::setThemeSearchPaths(QStringList{QDir::homePath() + "/.local/share/icons", QDir::homePath() + "/.local/share/flatpak/exports/share/icons", "/var/lib/flatpak/exports/share/icons", "/usr/share/icons", "/usr/local/share/icons"});
    QIcon::setThemeName("Nexos");
    QIcon::setFallbackThemeName("hicolor");
    QFont f("Inter");
    f.setPixelSize(13);
    f.setStyleHint(QFont::SansSerif);
    g.setFont(f);

    QNetworkProxyFactory::setUseSystemConfiguration(true);
    Config config;
    Apps apps;
    Sys sys(mode == "shell" || mode == "settings");
    std::unique_ptr<Windows> wins;
    std::unique_ptr<Notifs> notifs;
    Greetd greetd;
    if (mode == "shell" || mode == "monitor") wins = std::make_unique<Windows>();
    if (mode == "shell") notifs = std::make_unique<Notifs>();

    QLocalServer srv;
    if (mode != "greeter" && mode != "open" && mode != "play") {
        QLocalServer::removeServer(QString::fromStdString(sockPath(mode)));
        srv.listen(QString::fromStdString(sockPath(mode)));
        QObject::connect(&srv, &QLocalServer::newConnection, &g, [&] {
            while (auto *c = srv.nextPendingConnection()) QObject::connect(c, &QLocalSocket::disconnected, &g, [&, c] { sys.emitMessage(QString::fromUtf8(c->readAll())); c->deleteLater(); });
        });
    }
    QQmlApplicationEngine e;
    e.addImageProvider("icon", new IconProvider);
    e.addImageProvider("sym", new SymProvider);
    e.addImageProvider("pic", new PicProvider);
    qmlRegisterType<Iris>("Nexos.Native", 1, 0, "Iris");
    qmlRegisterType<Graph>("Nexos.Native", 1, 0, "Graph");
    qmlRegisterType<Tasks>("Nexos.Native", 1, 0, "Tasks");
    qmlRegisterType<SaverArt>("Nexos.Native", 1, 0, "SaverArt");
    qmlRegisterType<WatchFile>("Nexos.Native", 1, 0, "WatchFile");
    qmlRegisterType<NoteTool>("Nexos.Native", 1, 0, "NoteTool");
    qmlRegisterType<Camera>("Nexos.Native", 1, 0, "Webcam");
    qmlRegisterType<Memo>("Nexos.Native", 1, 0, "Memo");
    qmlRegisterType<Stage>("Nexos.Native", 1, 0, "Stage");
    qmlRegisterType<Pad>("Nexos.Native", 1, 0, "Pad");
    qmlRegisterType<Chars>("Nexos.Native", 1, 0, "Chars");
    qmlRegisterType<Reader>("Nexos.Native", 1, 0, "Reader");
    qmlRegisterType<Vault>("Nexos.Native", 1, 0, "Vault");
    qmlRegisterType<Sketch>("Nexos.Native", 1, 0, "Sketch");
    qmlRegisterType<Voice>("Nexos.Native", 1, 0, "Voice");
    qmlRegisterType<Phone>("Nexos.Native", 1, 0, "Phone");
    auto *x = e.rootContext();
    x->setContextProperty("Config", &config);
    x->setContextProperty("Apps", &apps);
    x->setContextProperty("Sys", &sys);
    x->setContextProperty("Windows", wins.get());
    x->setContextProperty("Notifs", notifs.get());
    x->setContextProperty("Greetd", &greetd);
    x->setContextProperty("Args", QString::fromStdString(rest).split('\n', Qt::SkipEmptyParts));
    e.addImportPath("qrc:/qml");
    QObject::connect(&e, &QQmlApplicationEngine::quit, &g, &QCoreApplication::quit);
    QString page = mode == "shell" ? "shell/Shell" : "apps/" + QString::fromStdString(mode).replace(0, 1, QString(QChar(mode[0])).toUpper());
    e.load(QUrl("qrc:/qml/" + page + ".qml"));
    if (e.rootObjects().isEmpty()) return 1;
    if (mode == "shell") QObject::connect(&config, &Config::changed, &g, [&](const QString &) { config.apply(); });
    return g.exec();
}
