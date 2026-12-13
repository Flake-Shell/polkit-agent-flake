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

#define POLKIT_AGENT_I_KNOW_API_IS_SUBJECT_TO_CHANGE 1
#include <polkitagent/polkitagent.h>
#include <PolkitQt1/Subject>

#include "policykitagent.h"
#include "policykitagentgui.h"

#include <unistd.h>
#include <utility>

namespace LXQtPolicykit
{

PolicykitAgent::PolicykitAgent(PolicykitAgentGUI &gui)
    : m_gui(gui)
{
    connect(&m_gui, &PolicykitAgentGUI::identitySelected, this, &PolicykitAgent::startSession);
    connect(&m_gui, &PolicykitAgentGUI::dismissed, this, &PolicykitAgent::finishAuthentication);
    connect(&m_gui, &PolicykitAgentGUI::responseSubmitted, this, [this](const QString &response)
    {
        if (m_session)
            m_session->setResponse(response);
    });

    PolkitQt1::UnixSessionSubject session(getpid());
    registerListener(session, QStringLiteral("/org/lxqt/PolicyKit1/AuthenticationAgent"));
}

PolicykitAgent::~PolicykitAgent()
{
    stopSession();
}

void PolicykitAgent::initiateAuthentication(const QString &actionId,
                                            const QString &message,
                                            const QString &iconName,
                                            const PolkitQt1::Details &details,
                                            const QString &cookie,
                                            const PolkitQt1::Identity::List &identities,
                                            PolkitQt1::Agent::AsyncResult *result)
{
    Q_UNUSED(actionId);
    Q_UNUSED(iconName);
    Q_UNUSED(details);
    std::unique_ptr<PolkitQt1::Agent::AsyncResult> requestResult(result);
    if (m_result)
    {
        const QString info = tr("Another authentication is in progress. Please try again later.");
        m_gui.showBusy(tr("PolicyKit Information"), info);
        requestResult->setError(info);
        requestResult->setCompleted();
        return;
    }

    if (identities.isEmpty())
    {
        requestResult->setError(tr("Authentication failed"));
        requestResult->setCompleted();
        return;
    }

    QStringList identityNames;
    int defaultIdentity = 0;
    const uid_t uid = getuid();
    for (const auto &identity : identities)
    {
        if (POLKIT_IS_UNIX_USER(identity.identity())
            && static_cast<uid_t>(polkit_unix_user_get_uid(POLKIT_UNIX_USER(identity.identity()))) == uid)
        {
            defaultIdentity = identityNames.size();
        }
        identityNames.append(identity.toString());
    }

    m_result = std::move(requestResult);
    m_cookie = cookie;
    m_identities = identities;
    m_gui.begin(message, identityNames, defaultIdentity);
    startSession(defaultIdentity);
}

bool PolicykitAgent::initiateAuthenticationFinish()
{
    return true;
}

void PolicykitAgent::cancelAuthentication()
{
    finishAuthentication();
}

void PolicykitAgent::startSession(int identityIndex)
{
    if (!m_result)
        return;

    stopSession();
    m_infoShown = false;
    m_gui.clearPrompt();
    m_gui.setNotice({}, {});
    m_gui.selectIdentity(identityIndex);

    m_session = new PolkitQt1::Agent::Session(m_identities.at(identityIndex), m_cookie, nullptr, this);
    connect(m_session, &PolkitQt1::Agent::Session::request, this, &PolicykitAgent::request);
    connect(m_session, &PolkitQt1::Agent::Session::completed, this, &PolicykitAgent::completed);
    connect(m_session, &PolkitQt1::Agent::Session::showError, this, &PolicykitAgent::showError);
    connect(m_session, &PolkitQt1::Agent::Session::showInfo, this, &PolicykitAgent::showInfo);
    m_session->initiate();
}

void PolicykitAgent::stopSession()
{
    if (auto *session = std::exchange(m_session, nullptr))
    {
        session->disconnect(this);
        session->cancel();
        session->deleteLater();
    }
}

void PolicykitAgent::request(const QString &request, bool echo)
{
    // PAM can request another password after reporting a locked account.
    if (m_infoShown)
    {
        m_session->cancel();
        return;
    }

    m_gui.setPrompt(request, echo);
}

void PolicykitAgent::completed(bool gainedAuthorization)
{
    std::exchange(m_session, nullptr)->deleteLater();
    m_gui.clearPrompt();

    if (!m_gui.noticeTitle().isEmpty())
        m_gui.setNotice(m_gui.noticeTitle(), m_gui.noticeText(), true);
    else if (!gainedAuthorization)
        m_gui.setNotice(tr("Authorization Failed"), tr("Authentication failed"), true);
    else
        finishAuthentication();
}

void PolicykitAgent::showError(const QString &text)
{
    m_gui.setNotice(tr("PolicyKit Error"), text);
}

void PolicykitAgent::showInfo(const QString &text)
{
    m_infoShown = true;
    m_gui.clearPrompt();
    m_gui.setNotice(tr("PolicyKit Information"), text);
}

void PolicykitAgent::finishAuthentication()
{
    if (auto result = std::move(m_result))
    {
        stopSession();
        m_gui.hide();
        m_identities.clear();
        m_cookie.clear();
        result->setCompleted();
    }
}

} // namespace LXQtPolicykit
