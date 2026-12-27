// One copy of a document in Yjs, which does what a program of the judge says.
// YJudgeCopy in Pharo does the same: change both together.

import * as Y from 'yjs'
import { WebsocketProvider } from 'y-websocket'
import WebSocket from 'ws'
import { Authors } from './authors-copy.mjs'
import { decode, encode, encodeDelta } from './values.mjs'

const base64 = bytes => Buffer.from(bytes).toString('base64')
export const bytes = text => new Uint8Array(Buffer.from(text, 'base64'))

/** The positions of a text at which a character begins, and its end. */
const boundaries = type => {
  const result = [0]
  let position = 0
  for (const { insert } of type.toDelta()) {
    for (const each of typeof insert === 'string' ? insert : [insert]) {
      position += typeof insert === 'string' ? each.length : 1
      result.push(position)
    }
  }
  return result
}

const isText = type => type instanceof Y.Text
const isXml = type => type instanceof Y.XmlFragment
const isMap = type => type instanceof Y.Map

/** The shared types right inside of a type: those of its list, then those of its keys in order. */
const children = type => {
  const list = isText(type) ? type.toDelta().map(each => each.insert) : isMap(type) ? [] : type.toArray()
  const entries = isMap(type) ? [...type.entries()] : Object.entries(isText(type) || type instanceof Y.XmlElement ? type.getAttributes() : {})
  entries.sort(([a], [b]) => a < b ? -1 : 1)
  return [...list, ...entries.map(each => each[1])].filter(each => each instanceof Y.AbstractType)
}

const pathTo = (from, to) => {
  const path = []
  for (let type = to; type !== from && type._item !== null; type = type._item.parent) {
    const item = type._item
    if (item.parentSub !== null) {
      path.unshift(item.parentSub)
    } else {
      let index = 0
      for (let each = item.parent._start; each !== item; each = each.right) {
        if (!each.deleted && each.countable) {
          index += each.content instanceof Y.ContentString ? [...each.content.str].length : each.length
        }
      }
      path.unshift(index)
    }
  }
  return path
}

export class Copy {
  constructor ({ client, gc }) {
    this.doc = new Y.Doc({ gc })
    this.doc.clientID = client
    this.roots = [this.doc.getText('text'), this.doc.getArray('array'), this.doc.getMap('map'), this.doc.getXmlFragment('xml')]
    this.updates = []
    this.events = []
    this.snapshots = []
    this.authors = new Authors(this)
    this.manager = new Y.UndoManager(this.roots, { captureTimeout: 1e12 })
    this.doc.on('update', update => this.updates.push([base64(update)]))
    this.doc.on('updateV2', update => this.updates[this.updates.length - 1].push(base64(update)))
    this.roots.forEach((root, index) => root.observeDeep(events => this.noteEvents(index, root, events)))
  }

  noteEvents (index, root, events) {
    this.events.push([index, events.map(event => [
      pathTo(root, event.target),
      encodeDelta(event.delta),
      [...event.keys.entries()].sort(([a], [b]) => a < b ? -1 : 1).map(([key, { action, oldValue }]) => [key, action, encodeOld(oldValue)])
    ])])
  }

  /** Follow a message of the judge. */
  do (message, argument) { return this.authors.holding(() => this[message](argument)) }

  /** Do something, and tell which updates and events came of it. */
  noting (action) {
    this.updates = []
    this.events = []
    action()
    return { updates: this.updates, events: this.events }
  }

  /** Do something that writes in several transactions in Yjs, and in fewer ones in Pharo: tell all of it as one update. */
  together (action) {
    const before = Y.encodeStateVector(this.doc)
    const result = this.noting(action)
    return { ...result, updates: result.updates.length === 0 ? [] : [this.difference({ vector: base64(before) })] }
  }

  change ({ operations, origin }) {
    return this.noting(() => this.doc.transact(() => operations.forEach(each => this.perform(each)), origin))
  }

  apply ({ update, version }) {
    return this.noting(() => version === 1
      ? Y.applyUpdate(this.doc, bytes(update), 'remote')
      : Y.applyUpdateV2(this.doc, bytes(update), 'remote'))
  }

  undo () { return this.noting(() => this.manager.undo()) }
  redo () { return this.noting(() => this.manager.redo()) }
  stop () { this.manager.stopCapturing(); return this.noting(() => {}) }
  clear () { return this.noting(() => this.manager.clear()) }

  snapshot () {
    this.snapshots.push(Y.snapshot(this.doc))
    return this.noting(() => {})
  }

  /** What is known about authors. See Authors for each of these. */
  attach () { return this.noting(() => this.authors.attach()) }
  map (mapping) { return this.together(() => this.authors.map(mapping)) }
  settle () { return this.together(() => this.authors.settle()) }
  told (question) { return this.authors.told(question) }
  deltas () { return this.authors.deltas() }
  isComplete (revisions) { return this.authors.isComplete(revisions) }
  check (comparison) { return this.authors.check(comparison) }
  formats () { return this.authors.formats() }

  snapshotBytes () { return this.snapshots.map(each => base64(Y.encodeSnapshot(each))) }
  setSnapshots ({ snapshots }) {
    this.snapshots = snapshots.map(each => Y.decodeSnapshot(bytes(each)))
    return this.noting(() => {})
  }

  difference ({ vector }) {
    return [base64(Y.encodeStateAsUpdate(this.doc, bytes(vector))), base64(Y.encodeStateAsUpdateV2(this.doc, bytes(vector)))]
  }

  vector () { return base64(Y.encodeStateVector(this.doc)) }

  state () {
    return {
      content: JSON.stringify(this.roots.map(encode)),
      // A formatting value is taken apart in units. Half an emoji becomes U+FFFD, as in any UTF-8 file.
      xml: this.roots[3].toString().toWellFormed(),
      vector: this.vector(),
      snapshot: base64(Y.encodeSnapshot(Y.snapshot(this.doc))),
      snapshotV2: base64(Y.encodeSnapshotV2(Y.snapshot(this.doc))),
      update: base64(Y.encodeStateAsUpdate(this.doc)),
      updateV2: base64(Y.encodeStateAsUpdateV2(this.doc))
    }
  }

  /** What was in the document at the snapshots, and between them. Only a copy without garbage collection can tell. */
  history () {
    return this.snapshots.map((snapshot, index) => {
      const old = Y.createDocFromSnapshot(this.doc, snapshot)
      const before = this.snapshots[index - 1]
      return JSON.stringify([
        encodeDelta(old.getText('text').toDelta()),
        encode(old.getArray('array')),
        encode(old.getMap('map')),
        encode(old.getXmlFragment('xml')),
        encodeDelta(this.roots[0].toDelta(snapshot, before)),
        encodeDelta(this.roots[0].toDelta(undefined, snapshot)),
        encodeDelta(this.roots[0].toDelta(snapshot, before, (type, id) => ({ user: id.client, type }))),
        ...this.listsIn(snapshot)
      ])
    })
  }

  /**
   * The array and the map at a snapshot. Yjs asks each item whether its first element was there, and
   * takes the rest of the item for the same. That is wrong for items that were joined after the
   * snapshot, and Pharo cuts them first. `toDelta` does that here.
   */
  listsIn (snapshot) {
    return this.doc.transact(() => {
      this.roots[0].toDelta(snapshot)
      return [
        Y.typeListToArraySnapshot(this.roots[1], snapshot).map(encode),
        encode(Y.typeMapGetAllSnapshot(this.roots[2], snapshot))
      ]
    })
  }

  /** Cursors at some places, as bytes and where they are now. */
  places ({ numbers }) {
    return numbers.map((number, index) => {
      const type = this.target([number, number >> 3])
      if (isMap(type)) return null
      const all = isText(type) ? boundaries(type) : [...Array(type.length + 1).keys()]
      const assoc = index % 2 === 0 ? 0 : -1
      const place = Y.createRelativePositionFromTypeIndex(type, all[number % all.length], assoc)
      return [base64(Y.encodeRelativePosition(place)), JSON.stringify(Y.relativePositionToJSON(place))]
    })
  }

  locate ({ places }) {
    return places.map(place => {
      const position = Y.createAbsolutePositionFromRelativePosition(Y.decodeRelativePosition(bytes(place)), this.doc)
      return position && position.index
    })
  }

  /** Connect to a server, with the unmodified y-websocket. */
  connect ({ url, name }) {
    this.provider = new WebsocketProvider(url, name, this.doc, { WebSocketPolyfill: WebSocket, disableBc: true })
    return true
  }

  /** Break the connection as a bad network does, and y-websocket connects again. */
  cut () { this.provider.ws?.terminate(); return true }
  disconnect () { this.provider.disconnect(); return true }
  restore () { this.provider.connect(); return true }
  isSynced () { return this.provider.synced }
  leave () { this.provider?.destroy(); return true }

  say ({ value }) { this.provider.awareness.setLocalStateField('says', value); return true }

  /** What each client says, in the order of their numbers. */
  heard () {
    return JSON.stringify([...this.provider.awareness.getStates().entries()].sort(([a], [b]) => a - b).map(([client, state]) => [client, state.says ?? null]))
  }

  target (path) {
    let type = this.roots[path[0] % this.roots.length]
    for (const number of path.slice(1)) {
      const inner = children(type)
      if (inner.length === 0) return type
      type = inner[number % inner.length]
    }
    return type
  }

  perform (operation) {
    const type = this.target(operation.path)
    if (isText(type)) return this.performText(type, operation)
    if (isXml(type)) return this.performXml(type, operation)
    if (isMap(type)) return this.performMap(type, operation)
    return this.performArray(type, operation)
  }

  performText (type, { kind, index, count, string, value, embed, attributes, format, key }) {
    const all = boundaries(type)
    const size = all.length - 1
    const at = index % (size + 1)
    const end = Math.min(size, at + count)
    const given = attributes === null ? undefined : { ...attributes }
    switch (kind % 9) {
      case 0: case 1: case 2: return type.insert(all[at], string, given)
      case 3: return type.insertEmbed(all[at], decode(embed), given)
      case 4: return type.delete(all[at], all[end] - all[at])
      case 5: case 6: return type.format(all[at], all[end] - all[at], format)
      case 7: {
        const last = end + count
        const rest = last <= size ? all[last] - all[end] : all[size] - all[end] + last - size
        return type.applyDelta([
          { retain: all[at], attributes: index % 2 === 0 ? undefined : structuredClone(format) },
          { insert: string, attributes: given },
          { delete: all[end] - all[at] },
          { retain: rest, attributes: format }
        ])
      }
      case 8: return index % 3 === 0 ? type.removeAttribute(key) : type.setAttribute(key, decode(value))
    }
  }

  performArray (type, { kind, index, count, others }) {
    const at = index % (type.length + 1)
    switch (kind % 4) {
      case 0: return type.insert(at, [decode(others[0])])
      case 1: return type.insert(at, others.map(decode))
      case 2: return type.delete(at, Math.min(count, type.length - at))
      case 3: return type.push(others.map(decode))
    }
  }

  performMap (type, { kind, key, value }) {
    return kind % 4 === 3 ? type.delete(key) : type.set(key, decode(value))
  }

  performXml (type, { kind, index, count, node, key, value }) {
    const at = index % (type.length + 1)
    if (kind % 4 === 3 && type instanceof Y.XmlElement) {
      return index % 3 === 0 ? type.removeAttribute(key) : type.setAttribute(key, decode(value))
    }
    switch (kind % 4) {
      case 0: case 3: return type.insert(at, [decode(node)])
      case 1: return type.push([decode(node)])
      case 2: return type.delete(at, Math.min(count, type.length - at))
    }
  }
}

const encodeOld = value => value instanceof Y.AbstractType ? { $: 'type' } : encode(value)
