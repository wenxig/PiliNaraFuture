import { GM_xmlhttpRequest } from '$'
import { startFlutter } from './flutter'

function installBridge(app: Window) {
  app.addEventListener('message', (event) => {
    if (event.origin !== location.origin || event.source !== app ||
        event.data?.type !== 'pilinara-request' || event.ports.length !== 1) return
    const port = event.ports[0]
    const fail = (error: string) => {
      port.postMessage({ error })
      port.close()
    }
    try {
      const { method, url, headers, body, timeout } = event.data
      const target = new URL(url)
      if (target.protocol !== 'https:' || target.username || target.password || target.port ||
          !/(^|\.)(bilibili\.com|hdslb\.com|bilivideo\.com)$/.test(target.hostname)) {
        return fail('请求地址超出用户脚本授权范围')
      }
      const request = GM_xmlhttpRequest({
        method, url: target.href, headers, data: body, timeout,
        anonymous: true, redirect: 'error', responseType: 'arraybuffer',
        onload(response) {
          port.postMessage({
            status: response.status, headers: response.responseHeaders, body: response.response,
          }, [response.response])
          port.close()
        },
        ontimeout: () => fail('请求超时'),
        onerror: () => fail('网络请求失败'),
        onabort: () => fail('请求已取消'),
      })
      port.onmessage = () => request.abort()
    } catch (error) {
      fail(String(error))
    }
  })
}

declare const __WEB_FILES__: string

// Stopping Chrome before the parser creates the root can suppress the first paint.
if (document.documentElement) mount()
else {
  const observer = new MutationObserver(() => {
    if (!document.documentElement) return
    observer.disconnect()
    mount()
  })
  observer.observe(document, { childList: true })
}

function mount() {
  window.stop()
  const shell = document.implementation.createHTMLDocument('PiliNaraFuture')
  document.documentElement.replaceWith(shell.documentElement)
  document.body.style.margin = '0'

  // Keep Flutter history and the temporary source parameter inside the frame.
  const frame = document.createElement('iframe')
  frame.style.cssText = 'position:fixed;inset:0;width:100%;height:100%;border:0'
  frame.allowFullscreen = true
  frame.title = 'PiliNaraFuture'
  document.body.append(frame)
  const app = frame.contentWindow!
  const doc = frame.contentDocument!
  doc.open()
  doc.write('<!doctype html><html lang="zh-CN"><head><base href="/"><meta charset="utf-8"></head><body><span id="pili-loading">正在加载 PiliNaraFuture…</span></body></html>')
  doc.close()
  const url = new URL('/', location.href)
  url.searchParams.set('source', location.href)
  url.searchParams.set('userscript', '1')
  if (location.hash.startsWith('#/')) url.hash = location.hash
  app.history.replaceState(null, '', url.href)
  installBridge(app)

  const script = doc.createElement('script')
  script.src = URL.createObjectURL(new Blob([
    '(', startFlutter.toString(), ')(', __WEB_FILES__, ').catch(error => { document.body.textContent = String(error); console.error(error) })',
  ], { type: 'text/javascript' }))
  script.onload = () => URL.revokeObjectURL(script.src)
  script.onerror = () => { doc.body.textContent = 'PiliNaraFuture 启动脚本加载失败' }
  doc.head.append(script)
}
