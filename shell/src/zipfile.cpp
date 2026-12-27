#include "zipfile.h"
#include <QDate>
#include <QtEndian>
#include <zlib.h>
static void n2(QByteArray &b, quint16 v) { v = qToLittleEndian(v); b.append(reinterpret_cast<const char *>(&v), 2); }
static void n4(QByteArray &b, quint32 v) { v = qToLittleEndian(v); b.append(reinterpret_cast<const char *>(&v), 4); }
static quint32 at(const QByteArray &b, qsizetype i, int n) { return i < 0 || i + n > b.size() ? 0 : n == 2 ? qFromLittleEndian<quint16>(b.constData() + i) : qFromLittleEndian<quint32>(b.constData() + i); }
static QByteArray squash(const QByteArray &d) { z_stream z{}; if (deflateInit2(&z, 9, Z_DEFLATED, -15, 8, Z_DEFAULT_STRATEGY) != Z_OK) return {}; QByteArray o(deflateBound(&z, d.size()), 0); z.next_in = reinterpret_cast<Bytef *>(const_cast<char *>(d.constData())); z.avail_in = d.size(); z.next_out = reinterpret_cast<Bytef *>(o.data()); z.avail_out = o.size(); const int r = deflate(&z, Z_FINISH); o.resize(z.total_out); deflateEnd(&z); return r == Z_STREAM_END ? o : QByteArray(); }
QByteArray zipMake(const QMap<QString, QByteArray> &files)
{
    QByteArray o, dir; int k = 0; const QDate t = QDate::currentDate(); const quint16 day = quint16((t.year() - 1980) << 9 | t.month() << 5 | t.day());
    for (auto i = files.begin(); i != files.end(); ++i, k++) {
        const QByteArray n = i.key().toUtf8(), &d = i.value(); const QByteArray c = squash(d); const bool z = !c.isEmpty() && c.size() < d.size(); const QByteArray &w = z ? c : d; const quint32 crc = crc32(0, reinterpret_cast<const Bytef *>(d.constData()), d.size()), pos = o.size();
        QByteArray h; n2(h, 20); n2(h, 0x800); n2(h, z ? 8 : 0); n2(h, 0); n2(h, day); n4(h, crc); n4(h, w.size()); n4(h, d.size()); n2(h, n.size()); n2(h, 0);
        o += "PK\3\4"; o += h; o += n; o += w; dir += "PK\1\2"; n2(dir, 20 | 3 << 8); dir += h; n2(dir, 0); n2(dir, 0); n2(dir, 0); n4(dir, 0100644u << 16); n4(dir, pos); dir += n;
    }
    const quint32 pos = o.size(); o += dir; o += "PK\5\6"; n2(o, 0); n2(o, 0); n2(o, k); n2(o, k); n4(o, dir.size()); n4(o, pos); n2(o, 0); return o;
}
QByteArray zipRead(const QByteArray &b, const QString &name, int limit)
{
    const qsizetype e = b.lastIndexOf("PK\5\6"); if (e < 0) return {}; qsizetype p = at(b, e + 16, 4); const QByteArray want = name.toUtf8();
    for (int k = at(b, e + 10, 2); k > 0 && at(b, p, 4) == 0x02014b50; k--) {
        const int how = at(b, p + 10, 2), nl = at(b, p + 28, 2), xl = at(b, p + 30, 2), cl = at(b, p + 32, 2); const quint32 cs = at(b, p + 20, 4), us = at(b, p + 24, 4), h = at(b, p + 42, 4); const QByteArray n = b.mid(p + 46, nl); p += 46 + nl + xl + cl; if (n != want) continue;
        if (us > quint32(limit) || at(b, h, 4) != 0x04034b50) return {}; const qsizetype s = qsizetype(h) + 30 + at(b, h + 26, 2) + at(b, h + 28, 2); if (s + cs > b.size()) return {}; const QByteArray d = b.mid(s, cs); if (how == 0) return d; if (how != 8) return {};
        z_stream z{}; if (inflateInit2(&z, -15) != Z_OK) return {}; QByteArray o(us, 0); z.next_in = reinterpret_cast<Bytef *>(const_cast<char *>(d.constData())); z.avail_in = d.size(); z.next_out = reinterpret_cast<Bytef *>(o.data()); z.avail_out = o.size(); const int r = inflate(&z, Z_FINISH); const bool ok = r == Z_STREAM_END && z.total_out == us; inflateEnd(&z); return ok ? o : QByteArray();
    }
    return {};
}
