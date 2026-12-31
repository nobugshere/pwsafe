/*
 * Initial version created by Richard Powell
 * on Fri Dec 18 22:36:47 PST 2026
 *
 * Copyright (c) 2003-2026 Rony Shapiro <ronys@pwsafe.org>.
 * All rights reserved. Use of the code is allowed under the
 * Artistic License 2.0 terms, as specified in the LICENSE file
 * distributed with this code, or available from
 * http://www.opensource.org/licenses/artistic-license-2.0.php
 */

#ifndef _PWSHELP_H_
#define _PWSHELP_H_

#include <wx/html/helpctrl.h>

// Implement event filter that opens the system browser for external links in Help
class HtmlLinkFilter : public wxEventFilter
{
public:
  int FilterEvent(wxEvent& event) override
  {
    if (event.GetEventType() == wxEVT_HTML_LINK_CLICKED) {
      wxHtmlLinkEvent& htmlEvent = static_cast<wxHtmlLinkEvent&>(event);
      wxString href = htmlEvent.GetLinkInfo().GetHref();
      if (href.StartsWith("http://"))
        href = "https://" + href.Mid(7);
      if (href.StartsWith("https://")) {
        wxLaunchDefaultBrowser(href);
        return Event_Processed;
      }
    }
    return Event_Skip; // All other events pass through normally
  }
};


class PWSHelp : public wxHtmlHelpController
{
public:
  static PWSHelp& PWSGetHelpInstance() {
    static PWSHelp s_onlyOne;
    return s_onlyOne;
  }

  bool AddBook(wxString book)
  {
    if (book == m_lastAdd)    // FIXME: Do I need this?
      return true;

    m_lastAdd = book;
    return wxHtmlHelpController::AddBook(book);
  }

private:
  PWSHelp() : wxHtmlHelpController(wxHF_DEFAULT_STYLE)
  {
    SetTitleFormat("Password Safe Help: %s");
    wxEvtHandler::AddFilter(&m_linkFilter);
  }
  ~PWSHelp() { wxEvtHandler::RemoveFilter(&m_linkFilter); }
  PWSHelp(const PWSHelp&) = delete;
  PWSHelp& operator=(const PWSHelp&) = delete;

  wxString m_lastAdd;
  HtmlLinkFilter m_linkFilter;
};

#endif // !_PWSHELP_H_
