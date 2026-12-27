// Serialized into the frame's JS realm. Keep this function free of outer bindings.
export async function startFlutter(
  files: Record<string, string>,
  decoder: { js: string, wasm: string, alphabet: string },
  load: (url: string) => Promise<typeof import('brotli-dec-wasm/web')>,
  decode: (input: string, alphabet: string) => Uint8Array<ArrayBuffer>,
) {
  const url = URL.createObjectURL(new Blob([decoder.js], { type: 'text/javascript' }))
  const brotli = await load(url).finally(() => URL.revokeObjectURL(url))
  await brotli.default({ module_or_path: decode(decoder.wasm, decoder.alphabet) })

  async function unpack(path: string) {
    const bytes = brotli.decompress(decode(files[path]!, decoder.alphabet))
    return new Response(bytes as Uint8Array<ArrayBuffer>, {
      headers: { 'Content-Type': path.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream' },
    })
  }

  const originalFetch = window.fetch.bind(window)
  window.fetch = (input, init) => {
    const url = new URL(input instanceof Request ? input.url : input, document.baseURI)
    const path = decodeURIComponent(url.pathname.slice(1))
    if (url.origin === location.origin && Object.hasOwn(files, path)) return unpack(path)
    if (url.origin === location.origin && path.startsWith('assets/')) {
      return Promise.resolve(new Response(null, { status: 404 }))
    }
    return originalFetch(input, init)
  }

  async function scriptUrl(path: string) {
    const data = await (await unpack(path)).arrayBuffer()
    return URL.createObjectURL(new Blob([data], { type: 'text/javascript' }))
  }

  // Flutter imports CanvasKit as an ES module and fetches its WASM separately.
  const imports = document.createElement('script')
  imports.type = 'importmap'
  imports.textContent = JSON.stringify({ imports: {
    '/canvaskit/canvaskit.js': await scriptUrl('canvaskit/canvaskit.js'),
  } })
  document.head.append(imports)
  const main = await scriptUrl('main.dart.js')
  Object.assign(window, { piliEmbeddedMain: main })
  const bootstrap = await (await unpack('flutter_bootstrap.js')).text()
  const transport = await (await unpack('transport.js')).text()
  const entry = document.createElement('script')
  entry.src = URL.createObjectURL(new Blob([
    transport, '\n;', bootstrap,
  ], { type: 'text/javascript' }))
  window.addEventListener('flutter-first-frame', () => {
    document.getElementById('pili-loading')?.remove()
    for (const url of [entry.src, main]) URL.revokeObjectURL(url)
  }, { once: true })
  entry.onerror = () => { document.body.textContent = 'Flutter 启动脚本加载失败' }
  document.head.append(entry)
}
