#include <algorithm>
#include "clips.h"
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>
#include <QProcess>
#include <QtEndian>
#include <cstdio>
#include <sys/stat.h>
int runClip(int, char **)
{
    if (qgetenv("CLIPBOARD_STATE") != "data") return 0; // empty, or marked as secret
    umask(077); const QString run = qEnvironmentVariable("XDG_RUNTIME_DIR"), dir = run + "/nexos-clips"; if (run.isEmpty()) return 1; QDir().mkpath(dir);
    QFile in; if (!in.open(stdin, QFile::ReadOnly)) return 1; const QByteArray d = in.read((24 << 20) + 1); if (d.isEmpty() || d.size() > 24 << 20) return 0;
    const bool png = d.startsWith("\x89PNG"), img = png || d.startsWith("\xff\xd8\xff") || d.startsWith("GIF8") || d.startsWith("BM") || (d.startsWith("RIFF") && d.mid(8, 4) == "WEBP");
    if (!img && (d.size() > 1 << 20 || d.trimmed().isEmpty() || d.contains('\0'))) return 0;
    // Password managers say when something is secret. Nexos Passwords leaves a note of its own.
    QFile s(run + "/nexos-secret"); if (s.open(QFile::ReadOnly) && s.readAll().trimmed() == QCryptographicHash::hash(d, QCryptographicHash::Sha256).toHex()) return 0;
    { QProcess p; p.start("wl-paste", {"--list-types"}); if (p.waitForFinished(1500)) { const QByteArray t = p.readAll(); if (t.contains("passwordManagerHint")) return 0; if (!img && t.contains("image/") && d.trimmed().startsWith('<')) return 0; } }
    const QString ext = img ? ".png" : ".txt"; QDir q(dir); auto old = q.entryInfoList({"*.png", "*.txt"}, QDir::Files, QDir::Name | QDir::Reversed);
    for (const auto &f : old) if (f.size() == d.size()) { QFile o(f.filePath()); if (o.open(QFile::ReadOnly) && o.readAll() == d) { o.close(); o.remove(); } }
    QFile o(dir + "/" + QString::number(QDateTime::currentMSecsSinceEpoch()) + ext); if (o.open(QFile::WriteOnly)) o.write(d);
    old = q.entryInfoList({"*.png", "*.txt"}, QDir::Files, QDir::Name | QDir::Reversed); qint64 sum = 0; for (int i = 0; i < old.size(); i++) { sum += old[i].size(); if (i >= 60 || sum > 60 << 20) QFile::remove(old[i].filePath()); }
    return 0;
}
int runRects()
{
    QLocalSocket s; s.connectToServer(qEnvironmentVariable("WAYFIRE_SOCKET")); if (!s.waitForConnected(1000)) return 1;
    const QByteArray j = R"({"method":"window-rules/list-views","data":{}})"; const quint32 n = qToLittleEndian<quint32>(j.size()); s.write(reinterpret_cast<const char *>(&n), 4); s.write(j); s.flush();
    QByteArray b; while (b.size() < 4 && s.waitForReadyRead(2000)) b += s.readAll(); if (b.size() < 4) return 1; const quint32 len = qFromLittleEndian<quint32>(b.constData()); while (b.size() < int(len + 4) && s.waitForReadyRead(2000)) b += s.readAll();
    QList<QJsonObject> l; for (const auto &v : QJsonDocument::fromJson(b.mid(4, len)).array()) { const auto o = v.toObject(); if (o["type"].toString() == "toplevel" && o["mapped"].toBool() && !o["minimized"].toBool() && o["geometry"].toObject()["width"].toInt() >= 20) l << o; }
    std::stable_sort(l.begin(), l.end(), [](const QJsonObject &x, const QJsonObject &y) { return x["last-focus-timestamp"].toDouble() > y["last-focus-timestamp"].toDouble(); });   // the one in front first
    for (const auto &o : l) { const auto g = o["geometry"].toObject(); printf("%d,%d %dx%d %d %s %s\n", g["x"].toInt(), g["y"].toInt(), g["width"].toInt(), g["height"].toInt(), o["id"].toInt(), o["output-name"].toString("-").toUtf8().constData(), o["title"].toString().replace('\n', ' ').toUtf8().constData()); }
    return l.isEmpty() ? 1 : 0;
}
