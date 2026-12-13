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

#ifndef SRC_POLICYKITAGENT_H_
#define SRC_POLICYKITAGENT_H_

#include <QtCore/qtmetamacros.h>
#include <polkitqt1-agent-listener.h>
#include <polkitqt1-identity.h>

#include <QString>
#include <memory>

namespace PolkitQt1::Agent {
class AsyncResult;
class Session;
}  // namespace PolkitQt1::Agent

namespace LXQtPolicykit {

class PolicykitAgentGUI;

class PolicykitAgent : public PolkitQt1::Agent::Listener {
  Q_OBJECT

 public:
  explicit PolicykitAgent(PolicykitAgentGUI& gui);
  ~PolicykitAgent() override;

 public slots:
  void initiateAuthentication(const QString& actionId, const QString& message,
                              const QString& iconName,
                              const PolkitQt1::Details& details,
                              const QString& cookie,
                              const PolkitQt1::Identity::List& identities,
                              PolkitQt1::Agent::AsyncResult* result) override;
  bool initiateAuthenticationFinish() override;
  void cancelAuthentication() override;

 private:
  void startSession(int identityIndex);
  void stopSession();
  void finishAuthentication();
  void request(const QString& request, bool echo);
  void completed(bool gainedAuthorization);
  void showError(const QString& text);
  void showInfo(const QString& text);

  PolicykitAgentGUI& m_gui;
  std::unique_ptr<PolkitQt1::Agent::AsyncResult> m_result;
  PolkitQt1::Agent::Session* m_session = nullptr;
  PolkitQt1::Identity::List m_identities;
  QString m_cookie;
  bool m_infoShown = false;
};

}  // namespace LXQtPolicykit

#endif  // SRC_POLICYKITAGENT_H_
