import assert from 'node:assert/strict'
import { test } from 'node:test'
import { alphabet, decode91, encode91 } from '../../packages/tampermonkey/base91.mts'

test('Base91 survives JS string embedding and partial final pairs', () => {
  assert.equal(new Set(alphabet).size, 91)
  assert.doesNotMatch(alphabet, /["'\\]/)
  const data = Uint8Array.from({ length: 1024 }, (_, i) => i)
  for (let size = 0; size <= data.length; size++) {
    const input = data.subarray(0, size)
    assert.deepEqual(decode91(encode91(input), alphabet), input)
  }
  for (const byte of [0, 88, 89, 255]) {
    const input = new Uint8Array(4096).fill(byte)
    assert.deepEqual(decode91(encode91(input), alphabet), input)
  }
})
