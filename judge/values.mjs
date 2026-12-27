// How the judge and Pharo tell each other values that JSON cannot hold.
// {"$": kind, "v": ...} stands for such a value, in both directions.

import * as Y from 'yjs'

/** Make the value, or the shared type, that Pharo asked for. */
export const decode = value => {
  if (value === null || typeof value !== 'object') return value
  if (Array.isArray(value)) return value.map(decode)
  switch (value.$) {
    case undefined:
      return Object.fromEntries(Object.entries(value).map(([key, each]) => [key, decode(each)]))
    case 'undefined': return undefined
    case 'float': return Number(value.v)
    case 'bigint': return BigInt(value.v)
    case 'bytes': return new Uint8Array(Buffer.from(value.v, 'base64'))
    case 'document': return new Y.Doc({ guid: value.v })
    case 'array': return Y.Array.from(value.v.map(decode))
    case 'map': return new Y.Map(value.v.map(([key, each]) => [key, decode(each)]))
    case 'text': return new Y.Text(value.v)
    case 'xmlText': return new Y.XmlText(value.v)
    case 'hook': {
      const hook = new Y.XmlHook(value.name)
      value.v.forEach(([key, each]) => hook.set(key, decode(each)))
      return hook
    }
    case 'fragment': {
      const fragment = new Y.XmlFragment()
      fragment.insert(0, value.v.map(decode))
      return fragment
    }
    case 'element': {
      const element = new Y.XmlElement(value.name)
      value.a.forEach(([key, each]) => element.setAttribute(key, decode(each)))
      element.insert(0, value.v.map(decode))
      return element
    }
    default: throw new Error('unknown kind ' + value.$)
  }
}

const sorted = entries => entries.sort(([a], [b]) => a < b ? -1 : a > b ? 1 : 0)

/** Tell what a value is. Dictionaries become sorted lists of pairs, so that two of them can be compared as texts. */
export const encode = value => {
  if (value === undefined) return { $: 'undefined' }
  if (value === null || typeof value === 'string' || typeof value === 'boolean') return value
  if (typeof value === 'number') {
    return Number.isFinite(value) && !Object.is(value, -0) ? value : { $: 'float', v: Object.is(value, -0) ? '-0' : String(value) }
  }
  if (typeof value === 'bigint') return { $: 'bigint', v: value.toString() }
  if (Array.isArray(value)) return value.map(encode)
  if (value instanceof Uint8Array) return { $: 'bytes', v: Buffer.from(value).toString('base64') }
  if (value instanceof Y.Doc) return { $: 'document', v: value.guid }
  if (value instanceof Y.AbstractType) return encodeType(value)
  return { $: 'object', v: encodeEntries(Object.entries(value)) }
}

export const encodeEntries = entries => sorted(entries).map(([key, each]) => [key, encode(each)])

export const encodeDelta = delta => delta.map(({ insert, retain, delete: length, attributes }) => {
  const operation = insert !== undefined ? ['insert', encode(insert)] : retain !== undefined ? ['retain', retain] : ['delete', length]
  if (attributes) operation.push(encodeEntries(Object.entries(attributes)))
  return operation
})

const encodeType = type => {
  if (type instanceof Y.XmlText) return { $: 'xmlText', v: encodeDelta(type.toDelta()), a: encodeEntries(Object.entries(type.getAttributes())) }
  if (type instanceof Y.Text) return { $: 'text', v: encodeDelta(type.toDelta()), a: encodeEntries(Object.entries(type.getAttributes())) }
  if (type instanceof Y.XmlElement) return { $: 'element', name: type.nodeName, v: type.toArray().map(encode), a: encodeEntries(Object.entries(type.getAttributes())) }
  if (type instanceof Y.XmlFragment) return { $: 'fragment', v: type.toArray().map(encode) }
  if (type instanceof Y.XmlHook) return { $: 'hook', name: type.hookName, v: encodeEntries([...type.entries()]) }
  if (type instanceof Y.Map) return { $: 'map', v: encodeEntries([...type.entries()]) }
  if (type instanceof Y.Array) return { $: 'array', v: type.toArray().map(encode) }
  return { $: 'unknown' }
}
