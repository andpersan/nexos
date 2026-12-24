#pragma once
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>
#include <QObject>
#include <QVariant>
#include <QFile>
// Signs people in on the login screen by talking to greetd.
class Greetd : public QObject {
    Q_OBJECT
public:
    using QObject::QObject;
    Q_INVOKABLE QVariantList users() const
    {
        QVariantList out;
        QFile f("/etc/passwd");
        if (f.open(QFile::ReadOnly)) for (const auto &l : QString::fromUtf8(f.readAll()).split('\n')) {
            auto p = l.split(':');
            if (p.size() > 6 && p[2].toInt() >= 1000 && p[2].toInt() < 60000 && !p[6].contains("nologin") && !p[6].contains("false")) out << QVariantMap{{"user", p[0]}, {"name", p[4].section(',', 0, 0).isEmpty() ? p[0] : p[4].section(',', 0, 0)}};
        }
        return out;
    }
    Q_INVOKABLE void login(const QString &user, const QString &pass)
    {
        if (m_s) { m_s->abort(); m_s->deleteLater(); }
        m_s = new QLocalSocket(this); m_pass = pass; m_started = false; m_buf.clear();
        connect(m_s, &QLocalSocket::connected, this, [=, this] { send({{"type", "create_session"}, {"username", user}}); });
        connect(m_s, &QLocalSocket::errorOccurred, this, [this] { if (!m_started) emit failed("Can't reach the login service"); });
        connect(m_s, &QLocalSocket::readyRead, this, [this] { m_buf += m_s->readAll(); drain(); });
        m_s->connectToServer(qEnvironmentVariable("GREETD_SOCK"));
    }
signals:
    void failed(const QString &why);
    void success();
private:
    void send(const QJsonObject &o) { QByteArray j = QJsonDocument(o).toJson(QJsonDocument::Compact); quint32 n = j.size(); m_s->write(reinterpret_cast<const char *>(&n), 4); m_s->write(j); m_s->flush(); }
    void drain()
    {
        while (m_buf.size() >= 4) {
            quint32 n; memcpy(&n, m_buf.constData(), 4);
            if (m_buf.size() < int(4 + n)) return;
            auto o = QJsonDocument::fromJson(m_buf.mid(4, n)).object(); m_buf.remove(0, 4 + n);
            const QString t = o["type"].toString();
            if (t == "auth_message") {
                const QString k = o["auth_message_type"].toString();
                if (k == "secret" || k == "visible") send({{"type", "post_auth_message_response"}, {"response", m_pass}});
                else send({{"type", "post_auth_message_response"}});
            } else if (t == "success") {
                if (m_started) { emit success(); return; }
                m_started = true; send({{"type", "start_session"}, {"cmd", QJsonArray{"nexos-session"}}, {"env", QJsonArray{}}});
            } else if (t == "error") {
                emit failed(o["error_type"].toString() == "auth_error" ? "That password isn't right" : o["description"].toString());
                send({{"type", "cancel_session"}}); m_s->flush();
            }
        }
    }
    QLocalSocket *m_s = nullptr; QString m_pass; QByteArray m_buf; bool m_started = false;
};
