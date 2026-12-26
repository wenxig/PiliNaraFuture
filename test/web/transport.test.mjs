import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { createServer } from 'node:http'
import { once } from 'node:events'
import { test } from 'node:test'
import { runInNewContext } from 'node:vm'

test('custom URL uses ordinary fetch even with userscript enabled', async () => {
  const server = createServer((req, res) => {
    assert.equal(req.method, 'POST')
    assert.equal(req.url, '/relay?url=https%3A%2F%2Fapi.bilibili.com')
    assert.equal(req.headers.cookie, undefined)
    assert.equal(req.headers['x-pili-cookie'], 'test=1')
    res.writeHead(206, { 'x-test': 'ok' })
    req.pipe(res)
  })
  server.listen(0, '127.0.0.1')
  await once(server, 'listening')
  try {
    const window = {}
    runInNewContext(readFileSync(new URL('../../web/transport.js', import.meta.url), 'utf8'), {
      window, location: { href: 'https://app.test/?userscript=1' },
      fetch, URL, AbortController, setTimeout, clearTimeout,
    })
    const url = 'http://127.0.0.1:' + server.address().port + '/relay?url=https%3A%2F%2Fapi.bilibili.com'
    const result = await window.piliRequest('POST', url, { Cookie: 'test=1' }, new Uint8Array([0, 255]), 3000, true).result
    assert.equal(result.status, 206)
    assert.match(result.headers, /x-test: ok/)
    assert.deepEqual([...new Uint8Array(result.body)], [0, 255])
  } finally {
    server.close()
  }
})
