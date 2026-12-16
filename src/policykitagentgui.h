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

#ifndef SRC_POLICYKITAGENTGUI_H_
#define SRC_POLICYKITAGENTGUI_H_

#include <QtCore/qcontainerfwd.h>
#include <QtCore/qlist.h>
#include <QtCore/qmap.h>
#include <QtCore/qtmetamacros.h>
#include <QtQmlIntegration/qqmlintegration.h>

#include <QObject>
#include <QQmlEngine>
#include <QString>
#include <Qt>
#include <QtTypes>
#include <memory>

class QQuickWindow;

namespace LXQtPolicykit {

class PolicykitAgentGUI : public QObject {
  Q_OBJECT
  QML_ELEMENT
  QML_UNCREATABLE("Owned by the authentication agent")
  Q_PROPERTY(Qt::LayoutDirection layoutDirection READ layoutDirection NOTIFY
                 layoutDirectionChanged)
  Q_PROPERTY(QVariantMap panelColors READ panelColors NOTIFY panelColorsChanged)
  Q_PROPERTY(
      QString seedColor READ seedColor NOTIFY personalizationThemeChanged)
  Q_PROPERTY(QString variant READ variant NOTIFY personalizationThemeChanged)
  Q_PROPERTY(QVariantMap lightSeedColors READ lightSeedColors NOTIFY
                 personalizationThemeChanged)
  Q_PROPERTY(QVariantMap darkSeedColors READ darkSeedColors NOTIFY
                 personalizationThemeChanged)
  Q_PROPERTY(QString message READ message NOTIFY authenticationChanged)
  Q_PROPERTY(
      QStringList identities READ identities NOTIFY authenticationChanged)
  Q_PROPERTY(int identityIndex READ identityIndex NOTIFY identityChanged)
  Q_PROPERTY(QString prompt READ prompt NOTIFY promptChanged)
  Q_PROPERTY(bool echo READ echo NOTIFY promptChanged)
  Q_PROPERTY(bool awaitingResponse READ awaitingResponse NOTIFY promptChanged)
  Q_PROPERTY(QString noticeTitle READ noticeTitle NOTIFY noticeChanged)
  Q_PROPERTY(QString noticeText READ noticeText NOTIFY noticeChanged)
  Q_PROPERTY(bool finalNotice READ finalNotice NOTIFY noticeChanged)

 public:
  PolicykitAgentGUI();
  ~PolicykitAgentGUI() override;

  bool isValid() const;
  void begin(const QString& message, const QStringList& identities,
             int identityIndex);
  void setPrompt(const QString& text, bool echo);
  void clearPrompt();
  void setNotice(const QString& title, const QString& text,
                 bool finalNotice = false);
  void selectIdentity(int index);
  void showBusy(const QString& title, const QString& text);
  void hide();

  Qt::LayoutDirection layoutDirection() const;
  const QVariantMap& panelColors() const { return m_panelColors; }
  const QString& seedColor() const { return m_seedColor; }
  const QString& variant() const { return m_variant; }
  const QVariantMap& lightSeedColors() const { return m_lightSeedColors; }
  const QVariantMap& darkSeedColors() const { return m_darkSeedColors; }
  const QString& message() const { return m_message; }
  const QStringList& identities() const { return m_identities; }
  int identityIndex() const { return m_identityIndex; }
  const QString& prompt() const { return m_prompt; }
  bool echo() const { return m_echo; }
  bool awaitingResponse() const { return m_awaitingResponse; }
  const QString& noticeTitle() const { return m_noticeTitle; }
  const QString& noticeText() const { return m_noticeText; }
  bool finalNotice() const { return m_finalNotice; }

  Q_INVOKABLE void submit(const QString& response);
  Q_INVOKABLE void chooseIdentity(int index);
  Q_INVOKABLE void dismiss();

 signals:
  void layoutDirectionChanged();
  void panelColorsChanged();
  void personalizationThemeChanged();
  void authenticationChanged();
  void identityChanged();
  void promptChanged();
  void noticeChanged();
  void authenticationBusy(const QString& title, const QString& text);
  void responseSubmitted(const QString& response);
  void identitySelected(int index);
  void dismissed();

 private:
  Q_SLOT void refreshPanelColors();
  Q_SLOT void refreshPersonalizationTheme();
  Q_SLOT void onPersonalizationSeedChanged(const QString& seedColor);
  Q_SLOT void onPersonalizationVariantChanged(const QString& variant);
  Q_SLOT void onPersonalizationPropertiesChanged(
      const QString& interface, const QVariantMap& changed,
      const QStringList& invalidated);
  void subscribePersonalizationTheme();
  bool updateSeedColor(const QString& raw);
  bool updateVariant(const QString& raw);
  void applyPersonalizationTheme();
  void show();

  QVariantMap m_panelColors;
  quint64 m_themeRequest = 0;
  QString m_seedColor;
  QString m_variant = QStringLiteral("tonal-spot");
  QVariantMap m_lightSeedColors;
  QVariantMap m_darkSeedColors;
  quint64 m_personalizationRequest = 0;
  QString m_message;
  QStringList m_identities;
  int m_identityIndex = -1;
  QString m_prompt;
  bool m_echo = false;
  bool m_awaitingResponse = false;
  QString m_noticeTitle;
  QString m_noticeText;
  bool m_finalNotice = false;
  QQmlEngine m_engine;
  std::unique_ptr<QQuickWindow> m_window;
};

}  // namespace LXQtPolicykit

#endif  // SRC_POLICYKITAGENTGUI_H_
