/* BEGIN_COMMON_COPYRIGHT_HEADER
 * (c)LGPL2+
 *
 * LXQt - a lightweight, Qt based, desktop toolset
 * https://lxqt.org
 *
 * Copyright: 2011-2012 Razor team
 * Authors:
 *   Petr Vanek <petr@scribus.info>
 *
 * This program or library is free software; you can redistribute it
 * and/or modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.

 * You should have received a copy of the GNU Lesser General
 * Public License along with this library; if not, write to the
 * Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
 * Boston, MA 02110-1301 USA
 *
 * END_COMMON_COPYRIGHT_HEADER */

#include "src/policykitagentgui.h"

#include <QtCore/qcontainerfwd.h>
#include <QtCore/qlist.h>
#include <QtCore/qmap.h>
#include <QtCore/qobjectdefs.h>
#include <QtCore/qstringfwd.h>
#include <QtCore/qswap.h>
#include <QtCore/qtmetamacros.h>
#include <QtCore/qtypeinfo.h>

#include <QColor>
#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusServiceWatcher>
#include <QDebug>
#include <QGuiApplication>
#include <QLatin1StringView>
#include <QObject>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QString>
#include <QStringLiteral>
#include <QVariant>
#include <Qt>
#include <QtLogging>
#include <QtTypes>
#include <cstdlib>
#include <memory>
#include <utility>

namespace {

const auto panelService = QStringLiteral("cc.charofstring.HuskyPanel");
const auto themePath = QStringLiteral("/cc/charofstring/HuskyPanel/Theme");
const auto themeInterface = QStringLiteral("cc.charofstring.HuskyPanel.Theme");
using PanelColors = QMap<QString, QString>;

}  // namespace

namespace LXQtPolicykit {

PolicykitAgentGUI::PolicykitAgentGUI() {
  connect(qGuiApp, &QGuiApplication::layoutDirectionChanged, this,
          &PolicykitAgentGUI::layoutDirectionChanged);
  QQmlEngine::setObjectOwnership(this, QQmlEngine::CppOwnership);
  QQmlComponent component(&m_engine);
  component.loadFromModule(QStringLiteral("LXQt.Policykit"),
                           QStringLiteral("AuthenticationDialog"));
  std::unique_ptr<QObject> root(component.createWithInitialProperties(
      {{QStringLiteral("controller"), QVariant::fromValue(this)}}));
  if (auto* window = qobject_cast<QQuickWindow*>(root.get())) {
    m_window.reset(window);
    root.release();

    qDBusRegisterMetaType<PanelColors>();
    auto bus = QDBusConnection::sessionBus();
    bus.connect(panelService, themePath, themeInterface,
                QStringLiteral("Changed"), this, SLOT(refreshPanelColors()));
    auto* watcher = new QDBusServiceWatcher(
        panelService, bus, QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(watcher, &QDBusServiceWatcher::serviceOwnerChanged, this,
            &PolicykitAgentGUI::refreshPanelColors);
    refreshPanelColors();
  } else {
    qWarning().noquote() << component.errorString();
  }
}

PolicykitAgentGUI::~PolicykitAgentGUI() = default;

bool PolicykitAgentGUI::isValid() const { return m_window != nullptr; }

Qt::LayoutDirection PolicykitAgentGUI::layoutDirection() const {
  return QGuiApplication::layoutDirection();
}

void PolicykitAgentGUI::refreshPanelColors() {
  const auto request = ++m_themeRequest;
  const auto message = QDBusMessage::createMethodCall(
      panelService, themePath, themeInterface, QStringLiteral("GetColors"));
  auto* watcher = new QDBusPendingCallWatcher(
      QDBusConnection::sessionBus().asyncCall(message), this);
  connect(watcher, &QDBusPendingCallWatcher::finished, this,
          [this, request](QDBusPendingCallWatcher* call) {
            const QDBusPendingReply<PanelColors> reply = *call;
            call->deleteLater();
            if (request != m_themeRequest) return;

            QVariantMap colors;
            if (!reply.isError()) {
              const auto panelColors = reply.value();
              for (auto it = panelColors.cbegin(); it != panelColors.cend();
                   ++it) {
                const auto color = QColor::fromString(it.value());
                if (color.isValid() && color.alpha() == 255)
                  colors.insert(it.key(), color);
              }
            }
            if (m_panelColors != colors) {
              m_panelColors = std::move(colors);
              emit panelColorsChanged();
            }
          });
}

void PolicykitAgentGUI::begin(const QString& message,
                              const QStringList& identities,
                              int identityIndex) {
  m_message = message;
  m_identities = identities;
  selectIdentity(identityIndex);
  clearPrompt();
  setNotice({}, {});
  emit authenticationChanged();
}

void PolicykitAgentGUI::setPrompt(const QString& text, bool echo) {
  m_prompt = text.trimmed().compare(QLatin1StringView("Password:"),
                                    Qt::CaseInsensitive) == 0
                 ? QCoreApplication::translate("PolicykitAgentGUI", "Password:")
                 : text;
  m_echo = echo;
  m_awaitingResponse = true;
  emit promptChanged();
  show();
}

void PolicykitAgentGUI::clearPrompt() {
  m_awaitingResponse = false;
  m_echo = false;
  m_prompt.clear();
  emit promptChanged();
}

void PolicykitAgentGUI::setNotice(const QString& title, const QString& text,
                                  bool finalNotice) {
  m_noticeTitle = title;
  m_noticeText = text;
  m_finalNotice = finalNotice;
  emit noticeChanged();
  if (!m_noticeTitle.isEmpty()) show();
}

void PolicykitAgentGUI::selectIdentity(int index) {
  m_identityIndex = index;
  emit identityChanged();
}

void PolicykitAgentGUI::showBusy(const QString& title, const QString& text) {
  show();
  emit authenticationBusy(title, text);
}

void PolicykitAgentGUI::submit(const QString& response) {
  if (!m_awaitingResponse || m_finalNotice) return;

  clearPrompt();
  emit responseSubmitted(response);
}

void PolicykitAgentGUI::chooseIdentity(int index) {
  if (!m_finalNotice && index >= 0 && index < m_identities.size() &&
      index != m_identityIndex)
    emit identitySelected(index);
}

void PolicykitAgentGUI::dismiss() { emit dismissed(); }

void PolicykitAgentGUI::show() {
  if (!m_window->isVisible()) {
    m_window->show();
    m_window->raise();
    m_window->requestActivate();
  }
}

void PolicykitAgentGUI::hide() {
  clearPrompt();
  m_window->hide();
}

}  // namespace LXQtPolicykit
