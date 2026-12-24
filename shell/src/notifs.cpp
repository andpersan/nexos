#include "notifs.h"
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDateTime>
#include <QDir>
#include <QImage>
Notifs::Notifs(QObject *parent) : QObject(parent)
{
    auto bus = QDBusConnection::sessionBus();
    bus.registerObject("/org/freedesktop/Notifications", this, QDBusConnection::ExportScriptableSlots | QDBusConnection::ExportScriptableSignals);
    bus.registerService("org.freedesktop.Notifications");
}
QString Notifs::GetServerInformation(QString &vendor, QString &version, QString &spec) { vendor = "Nexos"; version = NEXOS_VERSION; spec = "1.2"; return "Nexos"; }
void Notifs::CloseNotification(uint id) { emit withdrawn(id); emit NotificationClosed(id, 3); }
static QString saveImage(const QVariant &v, uint id)
{
    if (!v.canConvert<QDBusArgument>()) return {};
    const auto a = v.value<QDBusArgument>();
    int w = 0, h = 0, stride = 0, bits = 0, ch = 0; bool alpha = false; QByteArray d;
    a.beginStructure(); a >> w >> h >> stride >> alpha >> bits >> ch >> d; a.endStructure();
    if (w <= 0 || h <= 0 || w > 4096 || h > 4096 || bits != 8 || (ch != 3 && ch != 4) || stride < w * ch || d.size() < qsizetype(stride) * (h - 1) + w * ch) return {};
    QImage img(reinterpret_cast<const uchar *>(d.constData()), w, h, stride, ch == 4 ? QImage::Format_RGBA8888 : QImage::Format_RGB888);
    const QString p = qEnvironmentVariable("XDG_RUNTIME_DIR", QDir::tempPath()) + QString("/nexos-notify-%1.png").arg(id % 40);
    return img.scaled(128, 128, Qt::KeepAspectRatio, Qt::SmoothTransformation).save(p) ? p : QString();
}
uint Notifs::Notify(const QString &app, uint replaces, const QString &icon, const QString &summary, const QString &body, const QStringList &actions, const QVariantMap &hints, int timeout)
{
    uint id = replaces ? replaces : m_next++;
    QString image;
    for (const char *k : {"image-data", "image_data", "icon_data"}) if (image.isEmpty() && hints.contains(k)) image = saveImage(hints[k], id);
    if (image.isEmpty()) image = hints.value("image-path", hints.value("image_path")).toString();
    QVariantList acts;
    for (int i = 0; i + 1 < actions.size(); i += 2) acts << QVariantMap{{"key", actions[i]}, {"label", actions[i + 1]}};
    emit posted({{"id", id}, {"app", app}, {"icon", icon}, {"image", image}, {"summary", summary}, {"body", body}, {"actions", acts}, {"timeout", timeout}, {"urgency", hints.value("urgency", 1).toInt()}, {"desktop", hints.value("desktop-entry").toString()}, {"time", QDateTime::currentMSecsSinceEpoch()}});
    return id;
}
