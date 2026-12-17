#ifndef PET_OVERLAY_BACKEND_H
#define PET_OVERLAY_BACKEND_H

#include <QByteArray>
#include <QJsonArray>
#include <QJsonObject>
#include <QList>
#include <QObject>
#include <QUrl>
#include <QVariantList>

// Pet state fed by agent-shell-pet's NDJSON commands on stdin.  C++ owns
// all of it: parsing commands, remembering the current frame and cards,
// and computing the overlay geometry, so Main.qml only lays things out.
class PetBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool windowVisible READ windowVisible NOTIFY windowVisibleChanged)
    Q_PROPERTY(QUrl source READ source NOTIFY frameChanged)
    Q_PROPERTY(QVariantList cards READ cards NOTIFY frameChanged)
    Q_PROPERTY(bool cardsVisible READ cardsVisible NOTIFY frameChanged)
    Q_PROPERTY(bool lightTheme READ lightTheme NOTIFY frameChanged)
    Q_PROPERTY(int windowX READ windowX NOTIFY geometryChanged)
    Q_PROPERTY(int windowY READ windowY NOTIFY geometryChanged)
    Q_PROPERTY(int marginX READ marginX NOTIFY geometryChanged)
    Q_PROPERTY(int marginY READ marginY NOTIFY geometryChanged)
    Q_PROPERTY(QString position READ positionString NOTIFY geometryChanged)
    Q_PROPERTY(int windowWidth READ windowWidth NOTIFY geometryChanged)
    Q_PROPERTY(int windowHeight READ windowHeight NOTIFY geometryChanged)
    Q_PROPERTY(int spriteWidth READ spriteWidth NOTIFY geometryChanged)
    Q_PROPERTY(int spriteHeight READ spriteHeight NOTIFY geometryChanged)
    Q_PROPERTY(int cardLeft READ cardLeft NOTIFY geometryChanged)
    Q_PROPERTY(int cardTop READ cardTop NOTIFY geometryChanged)
    Q_PROPERTY(int spriteInset READ spriteInset NOTIFY geometryChanged)

public:
    explicit PetBackend(QObject *parent = nullptr) : QObject(parent) {}

    // Start consuming NDJSON commands from stdin (fd 0).
    void start();

    bool windowVisible() const { return m_windowVisible; }
    QUrl source() const { return m_source; }
    QVariantList cards() const;
    bool cardsVisible() const { return !m_collapsed && !m_cards.isEmpty(); }
    bool lightTheme() const { return m_lightTheme; }
    int windowX() const { return m_windowX; }
    int windowY() const { return m_windowY; }
    int marginX() const { return m_marginX; }
    int marginY() const { return m_marginY; }
    QString positionString() const { return m_position; }
    int windowWidth() const { return m_windowWidth; }
    int windowHeight() const { return m_windowHeight; }
    int spriteWidth() const { return m_spriteWidth; }
    int spriteHeight() const { return m_spriteHeight; }
    int cardLeft() const { return m_cardLeft; }
    int cardTop() const { return m_cardTop; }
    int spriteInset() const { return m_spriteInset; }

signals:
    void windowVisibleChanged();
    void frameChanged();
    void geometryChanged();

private:
    void handleLine(const QByteArray &line);
    void handleCommand(const QJsonObject &command);
    void setWindowVisible(bool visible);
    void recomputeGeometry();

    // Command state, mirroring the macOS helper's `Command` struct.
    double m_scale = 1.0;
    int m_marginX = 24;
    int m_marginY = 24;
    QString m_position = QStringLiteral("bottom-right");
    bool m_lightTheme = false;
    bool m_collapsed = false;
    bool m_windowVisible = false;
    QUrl m_source;

    struct Card
    {
        QString title;
        QString body;
        QString status;
    };
    QList<Card> m_cards;
    QString m_lastBubbleSignature; // detects new/changed text to un-collapse
    QByteArray m_pending;          // partial stdin line between reads

    // Derived geometry, recomputed on every command.
    int m_windowX = 0;
    int m_windowY = 0;
    int m_windowWidth = 192;
    int m_windowHeight = 208;
    int m_spriteWidth = 192;
    int m_spriteHeight = 208;
    int m_cardLeft = 0;
    int m_cardTop = 0;
    static constexpr int m_spriteInset = 18;
};

#endif // PET_OVERLAY_BACKEND_H
