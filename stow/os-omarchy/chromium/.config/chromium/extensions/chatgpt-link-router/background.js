const HOST = "com.dotfiles.chatgpt_link_router";

function isChatGPT(url) {
  try {
    const host = new URL(url).hostname;
    return host === "chatgpt.com" || host.endsWith(".chatgpt.com");
  } catch {
    return false;
  }
}

function isExternalWebLink(url) {
  try {
    const parsed = new URL(url);
    return (
      (parsed.protocol === "https:" || parsed.protocol === "http:") &&
      !isChatGPT(parsed.href)
    );
  } catch {
    return false;
  }
}

chrome.webNavigation.onCreatedNavigationTarget.addListener(async (details) => {
  if (details.sourceTabId < 0 || !isExternalWebLink(details.url)) return;

  try {
    const source = await chrome.tabs.get(details.sourceTabId);
    if (!isChatGPT(source.url)) return;

    const response = await chrome.runtime.sendNativeMessage(HOST, {
      url: details.url,
    });
    if (response?.opened) await chrome.tabs.remove(details.tabId);
  } catch {
    // Leave the Chromium tab open if the default-browser handoff fails.
  }
});
