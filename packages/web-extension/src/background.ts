import browser from 'webextension-polyfill'

browser.runtime.onMessage.addListener((message: unknown, sender: browser.Runtime.MessageSender) => {
  if (message !== 'open-app' || sender.frameId !== 0 || sender.tab?.id === undefined || !sender.url) return
  const source = new URL(sender.url)
  if (!['https://bilibili.com', 'https://www.bilibili.com'].includes(source.origin)) return
  const app = new URL(browser.runtime.getURL('index.html'))
  app.searchParams.set('source', source.href)
  return browser.tabs.update(sender.tab.id, { url: app.href }).then(() => undefined)
})
