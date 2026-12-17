// PetBackend: agent-shell-pet's NDJSON commands on stdin, turned into
// overlay state and geometry.  The command vocabulary and the notification
// card metrics mirror renderers/macos/Sources/AgentShellPetRenderer in the
// agent-shell-pet package, so the pet reads the same on every platform.

#include "backend.h"

#include <QDebug>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QScreen>
#include <QSocketNotifier>
#include <QVariantMap>

#include <unistd.h>
#include <utility>

namespace
{
// Sprite cell size, matching `agent-shell-pet--cell-width/height'.
constexpr double kCellWidth = 192.0;
constexpr double kCellHeight = 208.0;

// Notification card metrics from the macOS helper.
constexpr int kCardWidth = 276;
constexpr int kCardHeight = 72;
constexpr int kCardGap = 8;
constexpr int kCardToSpriteGap = 8;
constexpr int kCardPetOverlap = 20;
} // namespace

void PetBackend::start()
{
    auto *notifier = new QSocketNotifier(0, QSocketNotifier::Read, this);
    connect(notifier, &QSocketNotifier::activated, this,
            [this, notifier] {
                char buffer[16384];
                const qint64 read = ::read(0, buffer, sizeof buffer);
                if (read <= 0) {
                    // Emacs closed the pipe: quit instead of orphaning a
                    // window nobody will update.
                    QCoreApplication::quit();
                    return;
                }
                m_pending.append(buffer, static_cast<int>(read));
                int newline;
                while ((newline = m_pending.indexOf('\n')) >= 0) {
                    const QByteArray line = m_pending.left(newline);
                    m_pending.remove(0, newline + 1);
                    if (!line.trimmed().isEmpty())
                        handleLine(line);
                }
            });
}

void PetBackend::handleLine(const QByteArray &line)
{
    const QJsonDocument document = QJsonDocument::fromJson(line);
    if (!document.isObject()) {
        qWarning() << "pet-overlay: ignoring malformed command:" << line;
        return;
    }
    handleCommand(document.object());
}

void PetBackend::handleCommand(const QJsonObject &command)
{
    const QString type = command.value(QStringLiteral("type")).toString();

    if (type == QLatin1String("show")) {
        if (command.contains(QStringLiteral("scale")))
            m_scale = command.value(QStringLiteral("scale")).toDouble(1.0);
        m_marginX = qRound(command.value(QStringLiteral("marginX")).toDouble(m_marginX));
        m_marginY = qRound(command.value(QStringLiteral("marginY")).toDouble(m_marginY));
        if (command.contains(QStringLiteral("position")))
            m_position = command.value(QStringLiteral("position")).toString();
        m_collapsed = false;
        setWindowVisible(true);
    } else if (type == QLatin1String("frame")) {
        m_source = QUrl::fromLocalFile(command.value(QStringLiteral("path")).toString());
        m_lightTheme = command.value(QStringLiteral("cardTheme")).toString()
                       == QLatin1String("light");
        m_cards.clear();
        const QJsonArray notifications =
            command.value(QStringLiteral("notifications")).toArray();
        for (const QJsonValue &value : notifications) {
            const QJsonObject card = value.toObject();
            m_cards.append({card.value(QStringLiteral("title")).toString(),
                            card.value(QStringLiteral("body")).toString(),
                            card.value(QStringLiteral("cardStatus"))
                                .toString(QStringLiteral("thinking"))});
        }
        // No per-agent cards: fall back to the runtime's own bubble, like
        // the macOS helper's single-card mode.
        if (m_cards.isEmpty()
            && command.value(QStringLiteral("showBubble")).toBool(false)
            && !command.value(QStringLiteral("body")).toString().isEmpty()) {
            m_cards.append({command.value(QStringLiteral("title")).toString(),
                            command.value(QStringLiteral("body")).toString(),
                            command.value(QStringLiteral("cardStatus"))
                                .toString(QStringLiteral("thinking"))});
        }
        // A collapse (or a finished transient) is over once different text
        // arrives; identical repeats from animation ticks keep it hidden.
        QString signature;
        for (const Card &card : std::as_const(m_cards))
            signature += card.body + QChar('\n');
        if (signature != m_lastBubbleSignature)
            m_collapsed = false;
        m_lastBubbleSignature = signature;
        emit frameChanged();
    } else if (type == QLatin1String("collapse")) {
        m_collapsed = true;
        emit frameChanged();
    } else if (type == QLatin1String("clear")) {
        m_collapsed = false;
        m_cards.clear();
        m_lastBubbleSignature.clear();
        emit frameChanged();
    } else if (type == QLatin1String("hide")) {
        setWindowVisible(false);
    } else if (type == QLatin1String("quit")) {
        QCoreApplication::quit();
    } else {
        qWarning() << "pet-overlay: ignoring unknown command type:" << type;
    }

    recomputeGeometry();
}

void PetBackend::setWindowVisible(bool visible)
{
    if (m_windowVisible != visible) {
        m_windowVisible = visible;
        emit windowVisibleChanged();
    }
}

QVariantList PetBackend::cards() const
{
    QVariantList list;
    for (const Card &card : m_cards) {
        list.append(QVariantMap{{QStringLiteral("title"), card.title},
                                {QStringLiteral("body"), card.body},
                                {QStringLiteral("status"), card.status}});
    }
    return list;
}

void PetBackend::recomputeGeometry()
{
    m_spriteWidth = qMax(1, qRound(kCellWidth * m_scale));
    m_spriteHeight = qMax(1, qRound(kCellHeight * m_scale));

    const int cardCount = cardsVisible() ? m_cards.size() : 0;
    if (cardCount > 0) {
        // Cards stack down the left; the sprite rides at the right edge
        // with the top of the first card tucked under it, as on macOS.
        m_cardLeft = m_spriteInset;
        m_cardTop = qMax(0, m_spriteHeight - kCardPetOverlap);
        const int cardsHeight =
            cardCount * kCardHeight + (cardCount - 1) * kCardGap;
        m_windowWidth =
            m_spriteInset + kCardWidth + kCardToSpriteGap + m_spriteWidth;
        m_windowHeight = qMax(m_spriteHeight, m_cardTop + cardsHeight);
    } else {
        m_cardLeft = 0;
        m_cardTop = 0;
        m_windowWidth = m_spriteWidth;
        m_windowHeight = m_spriteHeight;
    }

    // Layer surfaces anchor to output corners (see main.cpp), but the
    // absolute coordinates still steer which output QtWayland picks and
    // position the window as a fallback when layer-shell is unavailable.
    QScreen *screen = QGuiApplication::primaryScreen();
    const QRect area = screen ? screen->geometry()
                              : QRect(0, 0, m_windowWidth + 2 * m_marginX,
                                      m_windowHeight + 2 * m_marginY);
    if (m_position == QLatin1String("top-left")) {
        m_windowX = area.left() + m_marginX;
        m_windowY = area.top() + m_marginY;
    } else if (m_position == QLatin1String("top-right")) {
        m_windowX = area.right() - m_windowWidth + 1 - m_marginX;
        m_windowY = area.top() + m_marginY;
    } else if (m_position == QLatin1String("bottom-left")) {
        m_windowX = area.left() + m_marginX;
        m_windowY = area.bottom() - m_windowHeight + 1 - m_marginY;
    } else { // bottom-right, the package default
        m_windowX = area.right() - m_windowWidth + 1 - m_marginX;
        m_windowY = area.bottom() - m_windowHeight + 1 - m_marginY;
    }

    emit geometryChanged();
}
