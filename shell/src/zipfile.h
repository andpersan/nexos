#pragma once
#include <QByteArray>
#include <QMap>
#include <QString>
// Just enough of the .zip format for App Maker projects
QByteArray zipMake(const QMap<QString, QByteArray> &files);
QByteArray zipRead(const QByteArray &zip, const QString &name, int limit = 40000000);
