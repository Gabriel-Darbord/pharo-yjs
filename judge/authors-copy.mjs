// What a copy of the judge knows about authors, for the programs of YJudgeAuthorsProgram in Pharo.
//
// PermanentUserData of Yjs writes in callbacks of setTimeout. Here they wait until `settle`, so that both
// sides write at the same moment and must send the same bytes.

import * as Y from 'yjs'
import { encode, encodeDelta, encodeEntries } from './values.mjs'

const rangesOf = set => [...set.clients.entries()].sort(([a], [b]) => a - b).map(([client, ranges]) => [client, ranges.map(({ clock, len }) => [clock, len])])
const sizeOf = content => typeof content === 'string' ? [...content].length : 1

/** Join texts that have the same attributes: the pieces of several people are one piece of the text. */
const joined = delta => {
  const result = []
  for (const [insert, attributes] of delta) {
    const last = result.at(-1)
    if (typeof insert === 'string' && typeof last?.[0] === 'string' && last[1] === attributes) last[0] += insert
    else result.push([insert, attributes])
  }
  return JSON.stringify(result)
}

const deltaAt = (text, snapshot) => joined(text.toDelta(snapshot).map(({ insert, attributes }) =>
  [encode(insert), JSON.stringify(encodeEntries(Object.entries(attributes ?? {})))]))

/** The names of the attributes that two lists of pairs do not have in common. */
const changedKeys = (before, after) => {
  const [old, now] = [before, after].map(each => new Map(each.map(([key, value]) => [key, JSON.stringify(value)])))
  return [...new Set([...old.keys(), ...now.keys()])].filter(key => (old.get(key) ?? 'null') !== (now.get(key) ?? 'null')).sort()
}

const isThere = (snapshot, id) => (snapshot.sv.get(id.client) ?? 0) > id.clock && !Y.isDeleted(snapshot.ds, id)

export class Authors {
  constructor (copy) {
    this.copy = copy
    this.doc = copy.doc
    this.users = null
    this.waiting = []
  }

  /** Do something, and keep what it wants to do later. */
  holding (action) {
    if (this.users === null) return action()
    const { setTimeout } = globalThis
    globalThis.setTimeout = callback => { this.waiting.push(callback) }
    try { return action() } finally { globalThis.setTimeout = setTimeout }
  }

  attach () { this.users ??= new Y.PermanentUserData(this.doc) }

  map ({ client, label, isFiltering }) {
    this.attach()
    this.holding(() => this.users.setUserMapping(this.doc, client, label, isFiltering ? { filter: ({ origin }) => origin !== 'elsewhere' } : {}))
  }

  /**
   * Run what waits. Yjs fails to record a deletion when the record of its label was replaced in the meantime:
   * see authors.mjs. Pharo records it after the callback that follows the new record, and so it is done here.
   */
  settle () {
    this.attach()
    while (this.waiting.length > 0) {
      const callback = this.waiting.shift()
      try { callback() } catch (error) {
        if (!(error instanceof TypeError) || this.waiting.length === 0) throw error
        this.waiting.push(callback)
      }
    }
  }

  /** All that is recorded, the label of each client, and who deleted each element that the document has ever had. */
  told ({ clients }) {
    this.attach()
    const deleters = []
    const vector = Y.decodeStateVector(Y.encodeStateVector(this.doc))
    for (const [client, end] of [...vector.entries()].sort(([a], [b]) => a - b)) {
      let last = null
      for (let clock = 0; clock < end; clock++) {
        const label = this.users.getUserByDeletedId(Y.createID(client, clock))
        if (last?.[2] === label) last[1]++
        else deleters.push(last = [client, 1, label])
      }
    }
    return {
      users: JSON.stringify(encode(this.doc.getMap('users'))),
      writers: clients.map(each => this.users.getUserByClientId(each)),
      deleted: [...this.users.dss.entries()].map(([label, set]) => [label, rangesOf(set)]),
      deleters
    }
  }

  /** The changes between the snapshots, and since each of them, with the label of who made them. */
  deltas () {
    const text = this.copy.roots[0]
    const change = (type, id) => ({ user: type === 'removed' ? this.users.getUserByDeletedId(id) : this.users.getUserByClientId(id.client), type })
    return this.copy.snapshots.map((snapshot, index) => JSON.stringify([
      encodeDelta(text.toDelta(snapshot, this.copy.snapshots[index - 1], change)),
      encodeDelta(text.toDelta(undefined, snapshot, change))
    ]))
  }

  /**
   * The formatting of each element that is in the text now. Who asks before and after a change sees what the change
   * did, and a program notes it: see YJudgeFormattingLog.
   */
  formats () {
    const attributes = {}
    const elements = []
    for (let item = this.copy.roots[0]._start; item !== null; item = item.right) {
      if (item.deleted) continue
      if (item.content instanceof Y.ContentFormat) {
        const { key, value } = item.content
        if (value === null) delete attributes[key]
        else attributes[key] = value
      } else {
        const { client, clock } = item.id
        const pairs = encodeEntries(Object.entries(attributes)).map(([key, value]) => [key, JSON.stringify(value)])
        const last = elements.at(-1)
        if (last?.[0] === client && last[1] + last[2] === clock && JSON.stringify(last[3]) === JSON.stringify(pairs)) last[2] += item.length
        else elements.push([client, clock, item.length, pairs])
      }
    }
    return { snapshot: Buffer.from(Y.encodeSnapshot(Y.snapshot(this.doc))).toString('base64'), elements }
  }

  /**
   * Whether the text still has all that it had at two snapshots. Pharo makes a YTextComparison to know it, which cuts
   * the items that a snapshot has only in part. `toDelta` cuts the same ones, and those that were undone stay cut.
   */
  isComplete ({ from, to }) {
    const text = this.copy.roots[0]
    const revisions = [from, to].map(each => this.copy.snapshots[each])
    text.toDelta(revisions[1], revisions[0])
    // Collected items were joined, so a snapshot can have a part of one.
    for (let item = text._start; item !== null; item = item.right) {
      if (!(item.content instanceof Y.ContentDeleted)) continue
      for (let offset = 0; offset < item.length; offset++) {
        const id = Y.createID(item.id.client, item.id.clock + offset)
        if (revisions.some(each => isThere(each, id))) return false
      }
    }
    return true
  }

  /**
   * Build both texts again from the spans of a YTextComparison alone, and look up each of their elements.
   * Answer what is wrong with them.
   */
  check ({ from, to, spans }) {
    const text = this.copy.roots[0]
    const [before, after] = [from, to].map(each => this.copy.snapshots[each])
    const wrong = []
    const expect = (isRight, what, span) => { if (!isRight) wrong.push(`${what}: ${JSON.stringify(span)}`) }
    const texts = { before: [], after: [] }
    const places = { before: 1, after: 1 }
    for (const span of spans) {
      const { kind, client, clock, length, content } = span
      expect(span.before === places.before && span.after === places.after, 'position', span)
      if (kind !== 'added') {
        texts.before.push([content, JSON.stringify(span.attributesBefore)])
        places.before += sizeOf(content)
      }
      if (kind !== 'removed') {
        texts.after.push([content, JSON.stringify(span.attributesAfter)])
        places.after += sizeOf(content)
      }
      const changed = kind === 'kept' ? changedKeys(span.attributesBefore, span.attributesAfter) : []
      expect(JSON.stringify(changed) === JSON.stringify(span.formatting.map(([key]) => key).sort()), 'formatting', span)
      for (const [, , candidates] of span.formatting) {
        for (const [writer, labels] of candidates) {
          expect(writer === null || (labels.at(-1) ?? null) === this.users.getUserByClientId(writer), 'the label of who formatted', span)
        }
      }
      expect((span.insertion.at(-1) ?? null) === this.users.getUserByClientId(client), 'who wrote', span)
      expect((span.deletion === null) === (kind !== 'removed'), 'whether it was removed', span)
      for (let each = clock; each < clock + length; each++) {
        const id = Y.createID(client, each)
        expect(isThere(before, id) === (kind !== 'added') && isThere(after, id) === (kind !== 'removed'), `kind of ${each}`, span)
        if (kind !== 'removed') continue
        const labels = [...this.users.dss.entries()].filter(([, set]) => Y.isDeleted(set, id)).map(([label]) => label)
        expect(JSON.stringify(labels) === JSON.stringify(span.deletion), `who removed ${each}`, span)
      }
    }
    expect(joined(texts.before) === deltaAt(text, before), 'the older text', joined(texts.before))
    expect(joined(texts.after) === deltaAt(text, after), 'the newer text', joined(texts.after))
    if (!this.doc.gc) {
      const plain = [before, after].map(each => Y.createDocFromSnapshot(this.doc, each).getText('text').toString())
      const built = [texts.before, texts.after].map(each => each.map(([content]) => typeof content === 'string' ? content : '').join(''))
      expect(plain.join('\n') === built.join('\n'), 'the plain texts', built)
    }
    return wrong
  }
}
