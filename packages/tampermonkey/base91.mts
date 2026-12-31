// Printable ASCII excluding both quotes and backslash, safe through JSON and JS strings.
export const alphabet = Array.from({ length: 94 }, (_, i) => String.fromCharCode(i + 33))
  .filter(c => !['"', "'", '\\'].includes(c)).join('')

export function encode91(input: Uint8Array) {
  const out = Buffer.alloc(Math.ceil(input.length * 16 / 13) + 2)
  let bits = 0, count = 0, offset = 0
  for (const byte of input) {
    bits |= byte << count
    count += 8
    if (count < 14) continue
    // 91² = 8192 + 89. The 89 extra pairs allow a 14th bit.
    const width = (bits & 8191) > 88 ? 13 : 14
    const pair = bits & ((1 << width) - 1)
    bits >>>= width
    count -= width
    out[offset++] = alphabet.charCodeAt(pair % 91)
    out[offset++] = alphabet.charCodeAt(Math.floor(pair / 91))
  }
  if (count) {
    out[offset++] = alphabet.charCodeAt(bits % 91)
    if (count > 7 || bits > 90) out[offset++] = alphabet.charCodeAt(Math.floor(bits / 91))
  }
  return out.toString('ascii', 0, offset)
}

export function decode91(input: string, alphabet: string) {
  const table = new Uint8Array(128)
  for (let i = 0; i < alphabet.length; i++) table[alphabet.charCodeAt(i)] = i
  const out = new Uint8Array(Math.ceil(input.length * 7 / 8))
  let bits = 0, count = 0, offset = 0
  for (let i = 0; i < input.length; i += 2) {
    const low = table[input.charCodeAt(i)]!
    if (i + 1 === input.length) {
      out[offset++] = bits | (low << count)
      break
    }
    const pair = low + 91 * table[input.charCodeAt(i + 1)]!
    bits |= pair << count
    count += (pair & 8191) > 88 ? 13 : 14
    while (count >= 8) {
      out[offset++] = bits
      bits >>>= 8
      count -= 8
    }
  }
  return out.subarray(0, offset)
}
