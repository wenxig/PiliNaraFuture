import { GM_xmlhttpRequest } from '$'

declare const __PILI_WEB_URL__: string
const app = new URL(__PILI_WEB_URL__)
if (location.origin === app.origin && location.pathname === app.pathname) {
  window.addEventListener('message', (event) => {
    if (event.origin !== app.origin || event.source !== window ||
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
} else if (['https://bilibili.com', 'https://www.bilibili.com'].includes(location.origin)) {
  app.searchParams.set('source', location.href)
  app.searchParams.set('userscript', '1')
  location.replace(app.href)
}
