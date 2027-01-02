/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
// Breeze with glass. Breeze draws everything. This only takes the solid ground away from under it and asks KWin to blur what is behind.
// There are two strengths: the bars, such as side panels and status bars, are as clear as the panel. The content, such as lists and text,
// is as dark as Konsole, so that it can be read over a white window too. Fields to type in and popups inside of a window stay solid,
// and so does the header, because the title bar above it is solid.

#include <KColorScheme>
#include <KWindowEffects>
#include <QAbstractScrollArea>
#include <QApplication>
#include <QFileInfo>
#include <QPainter>
#include <QPlatformSurfaceEvent>
#include <QPointer>
#include <QProxyStyle>
#include <QQuickItem>
#include <QQuickWidget>
#include <QQuickWindow>
#include <QSGSimpleRectNode>
#include <QStyleFactory>
#include <QStyleOption>
#include <QStylePlugin>
#include <QTimer>
#include <QWindow>

#include <functional>

static const char Glass[] = "_veil_glass";
static const char Scene[] = "_veil_scene";
static const char Watched[] = "_veil_watched";
static const char Page[] = "_veil_page";
static const char Plain[] = "_veil_plain";
static const bool debug = qEnvironmentVariableIsSet("VEIL_DEBUG");

// The glass of the panel, in one color. The layers and their strengths are the ones in glass.py, at the middle of the panel.
static QColor glass()
{
    static qint64 key = 0;
    static QColor mixed;
    const QPalette palette = qApp->palette();
    if (key != palette.cacheKey() || !mixed.isValid()) {
        key = palette.cacheKey();
        const QColor ground = palette.color(QPalette::Active, QPalette::Window);
        const QColor accent = KColorScheme(QPalette::Active, KColorScheme::Button).decoration(KColorScheme::FocusColor).color();
        qreal r = 0, g = 0, b = 0, a = 0;       // premultiplied
        const auto layer = [&](const QColor &color, qreal strength) {
            r = r * (1 - strength) + color.redF() * strength;
            g = g * (1 - strength) + color.greenF() * strength;
            b = b * (1 - strength) + color.blueF() * strength;
            a = a * (1 - strength) + strength;
        };
        layer(ground, 0.55);
        layer(accent, 0.10);
        layer(Qt::white, 0.0225);
        mixed = QColor::fromRgbF(r / a, g / a, b / a, a);
    }
    return mixed;
}

static constexpr qreal Content = 0.86;     // as in Veil.colorscheme of Konsole

// The color of content, on top of the glass that is under it already
static QColor onGlass(const QColor &color)
{
    const QColor under = glass();
    const qreal a = 1 - (1 - Content) / (1 - under.alphaF());
    // the glass is lighter than the content, so take that away again: together they are the plain color
    const auto channel = [&](qreal wanted, qreal below) {
        return qBound(0.0, (wanted * Content - below * under.alphaF() * (1 - a)) / a, 1.0);
    };
    return QColor::fromRgbF(channel(color.redF(), under.redF()), channel(color.greenF(), under.greenF()), channel(color.blueF(), under.blueF()), a);
}

static QColor content(QColor color)
{
    color.setAlphaF(Content);
    return color;
}

// The ground of a Qt Quick window: one of glass under the side bar, a solid one under the rest.
// The color of the window itself stays transparent, because Qt does not blend it the way it blends everything else.
class Ground : public QQuickItem
{
    Q_OBJECT
public:
    explicit Ground(QQuickItem *parent)
        : QQuickItem(parent)
    {
        setFlag(ItemHasContents);
        setZ(-100000);
    }

    static Ground *of(QQuickWindow *window, const QString &name, bool create = true)
    {
        auto ground = window->contentItem()->findChild<Ground *>(name, Qt::FindDirectChildrenOnly);
        if (!ground && create) {
            ground = new Ground(window->contentItem());
            ground->setObjectName(name);
        }
        return ground;
    }

    void show(const QRectF &rect, const QColor &color)
    {
        setPosition(rect.topLeft());
        setSize(rect.size());
        if (color != m_color) {
            m_color = color;
            update();
        }
    }

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override
    {
        auto node = static_cast<QSGSimpleRectNode *>(old);
        if (!node) {
            node = new QSGSimpleRectNode;
        }
        node->setRect(boundingRect());
        node->setColor(m_color);
        return node;
    }

private:
    QColor m_color;
};

class Style : public QProxyStyle
{
    Q_OBJECT
public:
    Style()
        : QProxyStyle(QStyleFactory::create(QStringLiteral("breeze")))
    {
    }

    using QProxyStyle::polish;
    using QProxyStyle::unpolish;

    void polish(QApplication *app) override
    {
        QProxyStyle::polish(app);
        const QString name = QFileInfo(QCoreApplication::applicationFilePath()).fileName();
        // the shell has glass of its own
        static const QStringList solid{QStringLiteral("plasmashell"), QStringLiteral("kwin_wayland"), QStringLiteral("ksmserver"),
            QStringLiteral("kscreenlocker_greet"), QStringLiteral("krunner"), QStringLiteral("ksplashqml"), QStringLiteral("konsole")};
        m_active = !solid.contains(name) && qApp->platformName().startsWith(QLatin1String("wayland"));
        if (m_active) {
            QQuickWindow::setDefaultAlphaBuffer(true);
            app->installEventFilter(this);
        }
    }

    void unpolish(QApplication *app) override
    {
        app->removeEventFilter(this);
        QProxyStyle::unpolish(app);
    }

    void polish(QWidget *widget) override
    {
        QProxyStyle::polish(widget);
        if (!m_active) {
            return;
        }
        thin(widget);
        if (wantsGlass(widget)) {
            widget->setProperty(Glass, true);
            widget->setAttribute(Qt::WA_TranslucentBackground);
            widget->setAttribute(Qt::WA_NoSystemBackground, false);     // so that PE_Widget below is called
            widget->setAttribute(Qt::WA_StyledBackground);
        }
    }

    void drawPrimitive(PrimitiveElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const override
    {
        if (element == PE_Widget && widget && widget->isWindow() && widget->property(Glass).toBool()) {
            painter->save();
            painter->setCompositionMode(QPainter::CompositionMode_Source);
            painter->fillRect(widget->rect(), glass());
            painter->restore();
        }
        const auto item = qstyleoption_cast<const QStyleOptionViewItem *>(option);
        if (item && (element == PE_PanelItemViewItem || element == PE_PanelItemViewRow) && onGlassWindow(widget)) {
            QStyleOptionViewItem copy(*item);
            highlight(copy);
            QProxyStyle::drawPrimitive(element, &copy, painter, widget);
            return;
        }
        QProxyStyle::drawPrimitive(element, option, painter, widget);
    }

    bool eventFilter(QObject *object, QEvent *event) override
    {
        switch (event->type()) {
        case QEvent::PlatformSurface:
            if (static_cast<QPlatformSurfaceEvent *>(event)->surfaceEventType() == QPlatformSurfaceEvent::SurfaceCreated && object->isWindowType()) {
                return addAlpha(static_cast<QWindow *>(object));
            }
            break;
        case QEvent::ApplicationPaletteChange:
            if (object == qApp) {
                QTimer::singleShot(0, this, &Style::recolor);
            }
            break;
        case QEvent::Resize:
            if (auto quick = qobject_cast<QQuickWidget *>(object); quick && quick->window()->property(Glass).toBool()) {
                glaze(quick->quickWindow(), quick);
            }
            break;
        case QEvent::PaletteChange:
            if (auto widget = qobject_cast<QWidget *>(object)) {
                thin(widget);
            }
            break;
        case QEvent::Show:
            if (auto widget = qobject_cast<QWidget *>(object)) {
                thin(widget);
                if (widget->isWindow() && widget->property(Glass).toBool()) {
                    blur(widget->windowHandle());
                }
                if (debug && widget->isWindow() && widget->property(Glass).toBool()) {
                    QTimer::singleShot(3000, widget, [widget] {
                        const auto children = widget->findChildren<QWidget *>();
                        for (const QWidget *w : children) {
                            if (w->isVisible() && w->width() > 100 && w->height() > 60) {
                                qWarning().noquote() << "WIDGET" << w->metaObject()->className() << w->objectName() << QRect(w->mapTo(widget, QPoint()), w->size()) << "autofill" << w->autoFillBackground()
                                                     << "role" << w->backgroundRole() << w->palette().color(w->backgroundRole()).name(QColor::HexArgb) << "opaque" << w->testAttribute(Qt::WA_OpaquePaintEvent)
                                                     << "nobg" << w->testAttribute(Qt::WA_NoSystemBackground) << "styled" << w->testAttribute(Qt::WA_StyledBackground);
                            }
                        }
                    });
                }
                if (auto quick = qobject_cast<QQuickWidget *>(widget); quick && quick->window()->property(Glass).toBool()) {
                    watch(quick->quickWindow(), quick);
                }
            } else if (auto window = qobject_cast<QQuickWindow *>(object); window && wantsGlass(window)) {
                watch(window, nullptr);
            }
            break;
        default:
            break;
        }
        return QProxyStyle::eventFilter(object, event);
    }

private:
    // The lists and texts of a window. Everything that has the color of the window itself is a bar, or belongs to one.
    static void thin(QWidget *widget)
    {
        auto area = qobject_cast<QAbstractScrollArea *>(widget->parentWidget());
        if (!area || area->viewport() != widget || !widget->window()->property(Glass).toBool()) {
            return;
        }
        if (area->inherits("KFilePlacesView")) {
            if (!area->property(Plain).isValid()) {
                area->setProperty(Plain, false);
                placesHeadings(area);
            }
            return;
        }
        const QPalette::ColorRole role = widget->backgroundRole();
        QPalette palette = ownPalette(widget);
        bool changed = false, plain = true;
        for (const auto group : {QPalette::Active, QPalette::Inactive, QPalette::Disabled}) {
            const QColor window = qApp->palette().color(group, QPalette::Window);
            QColor color = widget->palette().color(group, role);
            if (color.alpha() == 0 || color.alpha() == onGlass(color).alpha() || color.rgb() == window.rgb()) {
                continue;
            }
            plain = plain && color == qApp->palette().color(group, QPalette::Base);
            // Dolphin gives the inactive half of a split view a see-through color, which is meant to be mixed with the color of the window
            const qreal a = color.alphaF();
            color = QColor::fromRgbF(color.redF() * a + window.redF() * (1 - a), color.greenF() * a + window.greenF() * (1 - a), color.blueF() * a + window.blueF() * (1 - a));
            palette.setColor(group, role, onGlass(color));
            palette.setColor(group, QPalette::AlternateBase, secondRow());
            changed = true;
        }
        if (changed) {
            widget->setProperty(Plain, plain);
            widget->setPalette(palette);
            thinFrame(area);
        }
    }

    // Only what was set for this widget itself, so that everything else keeps following the color scheme
    static QPalette ownPalette(const QWidget *widget)
    {
        QPalette palette = widget->palette();
        palette.setResolveMask(widget->testAttribute(Qt::WA_SetPalette) ? palette.resolveMask() : 0);
        return palette;
    }

    // Breeze may paint a ground of its own together with the frame of a list
    static void thinFrame(QAbstractScrollArea *area)
    {
        QPalette palette = ownPalette(area);
        for (const auto group : {QPalette::Active, QPalette::Inactive, QPalette::Disabled}) {
            QColor base = qApp->palette().color(group, QPalette::Base);
            base.setAlpha(0);
            palette.setColor(group, QPalette::Base, base);
            palette.setColor(group, QPalette::AlternateBase, secondRow());      // for lists that paint their rows themselves
        }
        area->setPalette(palette);
    }

    // The color scheme has changed. Lists with a color of their own, like the ones of Dolphin, are looked after by their app.
    void recolor()
    {
        const auto windows = QApplication::topLevelWidgets();
        for (QWidget *window : windows) {
            if (!window->property(Glass).toBool()) {
                continue;
            }
            const auto areas = window->findChildren<QAbstractScrollArea *>();
            for (QAbstractScrollArea *area : areas) {
                QWidget *viewport = area->viewport();
                if (area->inherits("KFilePlacesView")) {
                    placesHeadings(area);
                }
                if (!viewport->property(Plain).toBool()) {
                    continue;
                }
                QPalette palette = ownPalette(viewport);
                for (const auto group : {QPalette::Active, QPalette::Inactive, QPalette::Disabled}) {
                    palette.setColor(group, viewport->backgroundRole(), onGlass(qApp->palette().color(group, QPalette::Base)));
                }
                viewport->setPalette(palette);
                thinFrame(area);
            }
            window->update();
        }
        for (const auto &again : std::as_const(m_scenes)) {
            again();
        }
    }

    // Only the main windows of KDE apps. Others may do things with their window that a clear ground would break, like video players.
    bool wantsGlass(const QWidget *widget) const
    {
        return widget->isWindow() && widget->inherits("KMainWindow") && widget->windowType() == Qt::Window
            && !widget->windowFlags().testFlag(Qt::FramelessWindowHint) && !widget->testAttribute(Qt::WA_TranslucentBackground)
            && !widget->testAttribute(Qt::WA_NoSystemBackground) && widget->styleSheet().isEmpty();
    }

    bool wantsGlass(const QQuickWindow *window) const
    {
        return window->isTopLevel() && !window->transientParent() && window->type() == Qt::Window
            && !window->flags().testFlag(Qt::FramelessWindowHint) && window->color().alpha() == 255;
    }

    // Qt Quick draws without a widget
    bool onGlassWindow(const QWidget *widget) const
    {
        return m_active && (!widget || widget->window()->property(Glass).toBool());
    }

    static QColor mix(const QColor &a, const QColor &b, qreal share)
    {
        return QColor::fromRgbF(a.redF() * (1 - share) + b.redF() * share, a.greenF() * (1 - share) + b.greenF() * share, a.blueF() * (1 - share) + b.blueF() * share);
    }

    static QColor secondRow()
    {
        QColor row = qApp->palette().color(QPalette::Active, QPalette::Text);
        row.setAlphaF(0.05);
        return row;
    }

    // Breeze paints the item under the mouse, and the selected one of an inactive window, in a dark blue that gets lost on glass
    static void highlight(QStyleOptionViewItem &item)
    {
        const QColor strong = qApp->palette().color(QPalette::Active, QPalette::Highlight);
        const QColor weak = qApp->palette().color(QPalette::Inactive, QPalette::Highlight);
        const bool selected = item.state & State_Selected;
        for (const auto group : {QPalette::Active, QPalette::Inactive, QPalette::Disabled}) {
            item.palette.setColor(group, QPalette::AlternateBase, secondRow());
            if (selected && item.palette.color(group, QPalette::Highlight).rgb() == weak.rgb() && weak != strong) {
                QColor color = strong;      // Qt Quick has the color of an inactive window in every group
                color.setAlphaF(0.75);
                item.palette.setColor(group, QPalette::Highlight, color);
            } else if (!selected && (item.state & State_MouseOver)) {
                const QColor accent = KColorScheme(QPalette::Active, KColorScheme::Button).decoration(KColorScheme::FocusColor).color();
                item.palette.setColor(group, QPalette::Highlight, mix(strong, accent, 0.5));       // Breeze makes it see-through
            }
        }
    }

    // KIO mixes the headings of the places with the color of the window, which is too dark for them on glass
    static void placesHeadings(QWidget *view)
    {
        QPalette palette = ownPalette(view);
        for (const auto group : {QPalette::Active, QPalette::Inactive, QPalette::Disabled}) {
            const QPalette app = qApp->palette();
            palette.setColor(group, QPalette::Window, mix(app.color(group, QPalette::Window), app.color(group, QPalette::WindowText), 0.45));
        }
        view->setPalette(palette);
    }

    // The alpha channel can only be asked for before the native window is made, and widgets are polished after that
    bool addAlpha(QWindow *window)
    {
        if (!window->isTopLevel() || window->format().alphaBufferSize() > 0 || !window->inherits("QWidgetWindow")) {
            return false;
        }
        const auto widgets = QApplication::topLevelWidgets();
        for (QWidget *widget : widgets) {
            if (widget->windowHandle() == window && wantsGlass(widget)) {
                QSurfaceFormat format = window->format();
                format.setAlphaBufferSize(8);
                window->setFormat(format);
                window->destroy();
                window->create();
                return true;        // everything else has got the event for the new window already
            }
        }
        return false;
    }

    void blur(QWindow *window)
    {
        if (window) {
            KWindowEffects::enableBlurBehind(window, true);
            KWindowEffects::enableBackgroundContrast(window, true, 1.0, 1.0, 1.15);     // as in plasmarc
        }
    }

    // --- Qt Quick: Kirigami apps, and pages inside of widget windows

    void watch(QQuickWindow *window, QQuickWidget *host)
    {
        if (window->property(Scene).toBool()) {
            return;
        }
        window->setProperty(Scene, true);
        QPointer<QQuickWindow> guard(window);
        QPointer<QQuickWidget> widget(host);
        const auto again = [this, guard, widget] {
            if (guard) {
                glaze(guard, widget);
            }
        };
        m_scenes.append(again);
        connect(window, &QWindow::widthChanged, this, again);
        connect(window, &QWindow::heightChanged, this, again);
        connect(window, &QQuickWindow::colorChanged, this, again);
        // Kirigami builds its side bar a moment after the window
        for (int wait : {0, 50, 200, 700, 2000}) {
            QTimer::singleShot(wait, this, again);
        }
        if (debug) {
            QTimer::singleShot(3000, this, [this, guard, widget] {
                if (guard) {
                    dump(widget ? static_cast<QQuickItem *>(widget->rootObject()) : guard->contentItem(), 0);
                }
            });
        }
    }

    // A drawer that is always open is a side bar. One that slides over the page stays solid, or the page would show through.
    static QQuickItem *sideBar(QQuickItem *item, const QSizeF &window, int depth = 0)
    {
        if (depth > 4) {
            return nullptr;
        }
        const auto children = item->childItems();
        for (QQuickItem *child : children) {
            if (child->isVisible() && child->inherits("QQuickPopupItem") && child->height() > window.height() * 0.8 && child->width() < window.width() * 0.5) {
                const qreal x = child->mapToScene({0, 0}).x();
                const bool atEdge = qAbs(x) < 1 || qAbs(x + child->width() - window.width()) < 1;
                if (atEdge && child->parent() && !child->parent()->property("modal").toBool()) {
                    return child;
                }
            }
            if (QQuickItem *found = sideBar(child, window, depth + 1)) {
                return found;
            }
        }
        return nullptr;
    }

    // Takes away the solid rectangles under the side bar. It can have several columns next to each other, like System Settings in a wide
    // window, and they can come later. Lists are left out: what is in them is content, and it changes while scrolling.
    // Popups are left alone, and so is the side bar when it is about the rest of the window.
    void uncover(QQuickItem *item, const QSizeF &bar, const std::function<void()> &again, int depth = 0)
    {
        if (depth > 14 || item->inherits("QQuickFlickable") || (depth > 0 && item->inherits("QQuickPopupItem")) || qobject_cast<Ground *>(item)) {
            return;
        }
        const QByteArray kind = item->metaObject()->className();
        const bool column = item->height() > bar.height() * 0.6 && item->width() > qMin(bar.width() * 0.9, 120.0);
        if (column && (kind.startsWith("QQuickRectangle") || kind.contains("ShadowedRectangle"))) {
            if (item->property("color").value<QColor>().alpha() == 255) {
                item->setProperty("color", QColor(Qt::transparent));
            }
            follow(item, SIGNAL(colorChanged()), again);
        }
        if (depth > 0 && !column) {     // look again once it has grown to a column
            follow(item, SIGNAL(heightChanged()), again);
            return;
        }
        follow(item, SIGNAL(childrenChanged()), again);
        const auto children = item->childItems();
        for (QQuickItem *child : children) {
            uncover(child, bar, again, depth + 1);
        }
    }

    void follow(QObject *object, const char *signal, const std::function<void()> &again)
    {
        auto timer = object->findChild<QTimer *>(QLatin1String(Watched), Qt::FindDirectChildrenOnly);
        const bool first = !timer;
        if (first) {
            timer = new QTimer(object);     // several changes at once are handled together
            timer->setObjectName(QLatin1String(Watched));
            timer->setSingleShot(true);
            timer->setInterval(0);
            connect(timer, &QTimer::timeout, this, again);
        }
        connect(object, signal, timer, SLOT(start()), Qt::UniqueConnection);
        if (!first) {
            return;
        }
        if (auto item = qobject_cast<QQuickItem *>(object); item && item->inherits("QQuickPopupItem")) {
            connect(item, &QQuickItem::widthChanged, timer, qOverload<>(&QTimer::start));
            connect(item, &QQuickItem::xChanged, timer, qOverload<>(&QTimer::start));
        }
    }

    void glaze(QQuickWindow *window, QQuickWidget *host)
    {
        const QColor solid = qApp->palette().color(QPalette::Active, QPalette::Window);
        QPointer<QQuickWindow> guard(window);
        QPointer<QQuickWidget> widget(host);
        const auto again = [this, guard, widget] {
            if (guard) {
                glaze(guard, widget);
            }
        };

        if (host) {     // a page inside of a widget window: as a whole it is a side bar, or it is not
            const QWidget *top = host->window();
            const int x = host->mapTo(top, QPoint()).x();
            const bool atEdge = !host->property(Page).toBool() && !host->testAttribute(Qt::WA_AlwaysStackOnTop)
                && (host->layoutDirection() == Qt::RightToLeft ? x + host->width() == top->width() : x == 0);
            if (host->rootObject() && atEdge && host->width() < top->width() * 0.55 && host->height() > top->height() * 0.6) {
                if (window->color() != Qt::transparent) {
                    host->setClearColor(Qt::transparent);
                }
                Ground::of(window, QStringLiteral("bar"))->show(QRectF({0, 0}, host->size()), glass());
                uncover(host->rootObject(), host->size(), again);
            } else if (host->rootObject() && (host->testAttribute(Qt::WA_AlwaysStackOnTop) || host->property(Page).toBool())) {
                // A page of System Settings. On top of everything else Qt would add up the opacity of the layers, and that ends up solid.
                // Below the widgets, like the side bar, it is the only layer.
                host->setProperty(Page, true);
                host->setAttribute(Qt::WA_AlwaysStackOnTop, false);
                Ground::of(window, QStringLiteral("rest"))->show(QRectF({0, 0}, host->size()), content(solid));
                uncover(host->rootObject(), host->size(), again);
            }
            return;
        }

        QQuickItem *bar = sideBar(window->contentItem(), window->size());
        if (!bar) {
            if (auto rest = Ground::of(window, QStringLiteral("rest"), false)) {       // the side bar is gone, for example because the window got narrow
                rest->show(QRectF({0, 0}, window->size()), content(solid));
                Ground::of(window, QStringLiteral("bar"))->show(QRectF(), glass());
                uncover(window->contentItem(), window->size(), again);
            }
            return;
        }
        if (!Ground::of(window, QStringLiteral("rest"), false)) {
            blur(window);
        }
        const QRectF rect(bar->mapToScene({0, 0}), bar->size());
        Ground::of(window, QStringLiteral("rest"))->show(rect.x() < 1 ? QRectF(rect.right(), 0, window->width() - rect.right(), window->height()) : QRectF(0, 0, rect.x(), window->height()), content(solid));
        Ground::of(window, QStringLiteral("bar"))->show(rect, glass());
        if (window->color() != Qt::transparent) {
            window->setColor(Qt::transparent);
        }
        uncover(bar, bar->size(), again);
        uncover(window->contentItem(), window->size(), again);
        follow(bar, SIGNAL(visibleChanged()), again);
    }

    void dump(QQuickItem *item, int depth)
    {
        if (!item || depth > 14) {
            return;
        }
        const QVariant color = item->property("color");
        const bool ground = color.isValid() && item->width() > 60 && item->height() > 60 && item->isVisible();
        if (ground || item->property("background").isValid()) {
            qWarning().noquote() << QString(depth * 2, QLatin1Char(' ')) + QString::fromLatin1(item->metaObject()->className())
                                 << QRectF(item->mapToScene({0, 0}), item->size()) << (color.isValid() ? color.value<QColor>().name(QColor::HexArgb) : QString())
                                 << (item->isVisible() ? "" : "hidden");
        }
        const auto children = item->childItems();
        for (QQuickItem *child : children) {
            dump(child, depth + 1);
        }
    }

    bool m_active = false;
    QList<std::function<void()>> m_scenes;
};

class StylePlugin : public QStylePlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QStyleFactoryInterface_iid FILE "veil.json")
public:
    QStyle *create(const QString &key) override
    {
        return key.compare(QLatin1String("veil"), Qt::CaseInsensitive) == 0 ? new Style : nullptr;
    }
};

#include "veilstyle.moc"
