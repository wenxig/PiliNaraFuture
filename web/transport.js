// This function runs in the application document. The userscript keeps its
// privileged request handle in its own isolated execution environment.
window.piliRequest = function (method, url, headers, body, timeout, relayed = false) {
  const controller = new AbortController()
  let cancel = () => controller.abort()
  let timer
  async function load() {
    if (!relayed && new URL(location.href).searchParams.get('userscript') === '1') {
      const channel = new MessageChannel()
      try {
        const reply = new Promise((resolve, reject) => {
          channel.port1.onmessage = ({ data }) => data.error ? reject(new Error(data.error)) : resolve(data)
          cancel = () => {
            channel.port1.postMessage('cancel')
            reject(new DOMException('请求已取消', 'AbortError'))
          }
        })
        timer = setTimeout(cancel, timeout)
        window.postMessage({ type: 'pilinara-request', method, url, headers, body, timeout },
          location.origin, [channel.port2])
        return await reply
      } finally {
        channel.port1.close()
      }
    }
    timer = setTimeout(cancel, timeout)
    // Custom relays use ordinary CORS, never the userscript's privileged handle.
    if (relayed) {
      headers = { ...headers }
      for (const key of Object.keys(headers)) {
        if (key.toLowerCase() === 'cookie') {
          headers['X-Pili-Cookie'] = headers[key]
          delete headers[key]
        }
      }
    }
    const response = await fetch(url, {
      method, headers, body, signal: controller.signal, credentials: 'omit',
      redirect: relayed ? 'error' : 'follow',
    })
    return {
      status: response.status,
      headers: Array.from(response.headers, ([key, value]) => key + ': ' + value).join('\r\n'),
      body: await response.arrayBuffer(),
    }
  }
  return { result: load().finally(() => clearTimeout(timer)), abort: () => cancel() }
}
