// A crowd: many clients of the unmodified y-websocket, which use one server together for a while.
//
//   node crowd.mjs [--clients 1000] [--documents 100] [--seconds 60] [--url ws://127.0.0.1:1234]
//
// Each client is a person with a document. They type, move their cursor, leave and come back or are followed
// by somebody else. Their connections break off, and their computers fall asleep without a word. In the end
// all copies of a document must be equal, also a new one that is read when all have left, and what the
// server holds must be back where it began. It prints what it found as JSON, and fails when that is wrong.
//
// The server must keep its documents, and answer /counts with a JSON object: `pid`, `memory` in bytes, and
// any numbers that have to be back in the end. YServerCounts in Pharo does that. Without --url, server.mjs is
// started, which has the unmodified server of @y/websocket-server.

import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { mkdtempSync, rmSync } from 'node:fs'
import http from 'node:http'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { monitorEventLoopDelay } from 'node:perf_hooks'
import { createInterface } from 'node:readline'
import { setTimeout as wait } from 'node:timers/promises'
import { parseArgs } from 'node:util'
import WebSocket from 'ws'
import { WebsocketProvider } from 'y-websocket'
import * as Y from 'yjs'

const { values: options } = parseArgs({
  options: {
    url: { type: 'string' },
    clients: { type: 'string', default: '1000' },
    documents: { type: 'string', default: '100' },
    seconds: { type: 'string', default: '60' },
    pause: { type: 'string', default: '2000' }, // milliseconds between two steps of a person, on average
    seed: { type: 'string', default: '1' }
  }
})
const [clients, documents, seconds, pause] = ['clients', 'documents', 'seconds', 'pause'].map(each => Number(options[each]))
const patience = 180 // seconds that anything may take in the end
process.setMaxListeners(0)

let state = Number(options.seed)
/** The generator mulberry32, so that two servers get people with the same habits. */
const random = () => {
  state = state + 0x6D2B79F5 | 0
  let t = Math.imul(state ^ state >>> 15, 1 | state)
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t
  return ((t ^ t >>> 14) >>> 0) / 4294967296
}
const below = number => Math.floor(random() * number)
const between = (least, most) => least + random() * (most - least)

// `refused` is about a server that says it has no place, and `not connected` about a system that lets nobody wait any more.
const tally = { refused: 0 }
const count = what => { tally[what] = (tally[what] ?? 0) + 1 }
const arrivals = []
const openings = []

/** A connection that can sleep with its computer: it reads nothing, and nobody tells the server when it is over. */
class Line extends WebSocket {
  sleep () { this.isAsleep = true; this.pause() }
  wake () { this.isAsleep = false; this.resume() }
  send (...all) { if (!this.isAsleep) super.send(...all) }
  close (...all) {
    if (this.isAsleep) lost.set(this, setTimeout(() => this.end(), 120000))
    else super.close(...all)
  }

  end () { clearTimeout(lost.get(this)); lost.delete(this); this.terminate() }
}
const lost = new Map()

class Person {
  constructor (room) {
    this.room = room
    room.people.push(this)
    this.arrive()
  }

  /** A person with an empty copy. */
  arrive () {
    this.doc = new Y.Doc()
    this.text = this.doc.getText('text')
    this.place = 0
    this.doc.on('update', () => this.room.probes.forEach(probe => probe.look(this)))
    this.provider = new WebsocketProvider(url, this.room.name, this.doc, { WebSocketPolyfill: Line, disableBc: true, connect: false })
    this.provider.on('status', ({ status }) => { if (status === 'connecting') this.since = performance.now() })
    this.provider.on('sync', isSynced => { if (isSynced) openings.push(performance.now() - this.since) })
    this.provider.on('connection-error', ({ message }) => count(message.endsWith(': 503') ? 'refused' : 'not connected'))
    this.provider.on('connection-close', event => { if (event !== null) count(`closed with ${event.code}`) })
    this.provider.on('closed', ({ code, reason }) => { throw new Error(`The server refuses a client: ${code} ${reason}`) })
    this.provider.awareness.setLocalStateField('user', { name: `Person ${this.doc.clientID}`, color: '#30bced' })
    this.come()
  }

  come () {
    this.isHere = true
    this.provider.connect()
  }

  get isListening () { return this.isHere && this.provider.synced && !this.provider.ws?.isAsleep }

  live () {
    this.timer = setTimeout(() => { this.step(); this.live() }, between(0, 2 * pause))
  }

  step () {
    if (!this.isHere || this.provider.ws?.isAsleep) return
    const chance = below(1000)
    if (chance < 7) return this.leave()
    if (chance < 14) return this.breakOff()
    if (chance < 18) return this.sleep()
    this.type()
  }

  leave () {
    count('left')
    this.isHere = false
    this.provider.disconnect()
    const isForGood = below(2) === 0
    this.pending = setTimeout(() => { if (isForGood) { this.discard(); this.arrive() } else this.come() }, between(1000, 20000))
  }

  breakOff () {
    if (this.provider.ws?.readyState !== WebSocket.OPEN) return
    count('broken off')
    this.provider.ws.terminate()
  }

  sleep () {
    const line = this.provider.ws
    if (line?.readyState !== WebSocket.OPEN) return
    count('asleep')
    line.sleep()
    this.room.probes.forEach(probe => probe.forget(this))
    this.pending = setTimeout(() => { if (this.provider.ws === line) line.wake() }, between(1000, 60000))
  }

  type () {
    count('typed')
    const { length } = this.text
    if (below(20) === 0) this.place = below(length + 1)
    this.place = Math.min(this.place, length)
    this.doc.transact(() => {
      if (length > 20000) {
        this.text.delete(below(length - 1000), 1000)
        this.place = Math.min(this.place, this.text.length)
      }
      if (below(10) === 0 && this.place > 5) {
        this.place -= 5
        this.text.delete(this.place, 5)
      } else {
        const word = Array.from({ length: 1 + below(8) }, () => 'etaoinshrdlu'[below(12)]).join('') + ' '
        this.text.insert(this.place, word)
        this.place += word.length
      }
    })
    this.provider.awareness.setLocalStateField('cursor', { anchor: this.place, head: this.place })
    if (this.isListening && below(10) === 0) this.room.probe(this)
  }

  discard () {
    this.isHere = false
    this.provider.destroy()
    this.doc.destroy()
  }

  /** Nothing more happens, except that this person comes back when they are away. */
  rest () {
    clearTimeout(this.timer)
    clearTimeout(this.pending)
    if (this.provider.ws?.isAsleep) this.provider.ws.wake()
    if (!this.isHere) this.come()
  }

  get content () { return contentOf(this.doc) }
}

const contentOf = doc => {
  if (doc.store.pendingStructs !== null || doc.store.pendingDs !== null) return null
  return JSON.stringify(doc.getText('text').toDelta()) + Buffer.from(Y.encodeSnapshot(Y.snapshot(doc))).toString('base64')
}

/** How long one change takes to those who are there when it is made. */
class Probe {
  constructor (room, writer) {
    this.room = room
    this.client = writer.doc.clientID
    this.clock = Y.getState(writer.doc.store, this.client)
    this.since = performance.now()
    this.waiting = new Map(room.people.filter(each => each !== writer && each.isListening).map(each => [each, each.provider.ws]))
  }

  look (person) {
    if (!this.waiting.has(person) || Y.getState(person.doc.store, this.client) < this.clock) return
    if (this.waiting.get(person) === person.provider.ws) arrivals.push(performance.now() - this.since)
    this.forget(person)
  }

  /** Also for who falls asleep: how long they sleep says nothing about the server. */
  forget (person) {
    this.waiting.delete(person)
    if (this.waiting.size === 0) this.room.probes.delete(this)
  }
}

class Room {
  constructor (name) {
    this.name = name
    this.people = []
    this.probes = new Set()
  }

  /** One at a time. Who left meanwhile would keep a probe for ever. */
  probe (writer) { this.probes = new Set([new Probe(this, writer)]) }

  get isEqual () {
    const first = this.people[0].content
    return first !== null && this.people.every(each => each.provider.synced && each.content === first)
  }
}

const until = async (what, isTrue) => {
  const end = Date.now() + patience * 1000
  while (!await isTrue()) {
    if (Date.now() > end) throw new Error(`Waited too long until ${what}`)
    await wait(500)
  }
}

const counts = () => new Promise((resolve, reject) => {
  http.get(`${url.replace('ws:', 'http:')}/counts`, { agent: false }, async answer => {
    let text = ''
    for await (const each of answer) text += each
    try { resolve(JSON.parse(text)) } catch (error) { reject(new Error(`No counts: ${text}`)) }
  }).on('error', reject)
})

/** Whether nothing is left of what came after these counts. The memory is for the reader to judge. */
const isBackAt = (first, last) => Object.keys(first).every(each => each === 'memory' || last[each] <= first[each])

/** The counts of a server that has nothing to do. Its connections need a moment to end, and when some never do, the last counts tell. */
const countsAtRest = async first => {
  let last = await counts()
  for (let end = Date.now() + patience * 1000; Date.now() < end;) {
    const previous = last
    await wait(1000)
    last = await counts()
    if (first === undefined ? isBackAt(previous, last) && isBackAt(last, previous) : isBackAt(first, last)) break
  }
  return last
}

/** Seconds of the processor and bytes of memory, as the system sees them. */
const usage = pid => {
  const [time, kilobytes] = execFileSync('ps', ['-o', 'time=,rss=', '-p', String(pid)], { encoding: 'utf8' }).trim().split(/\s+/)
  const [days, clock] = time.includes('-') ? time.split('-') : [0, time]
  return { processor: clock.split(':').reduce((sum, each) => sum * 60 + Number(each), 0) + days * 86400, resident: kilobytes * 1024 }
}

const rounded = number => Math.round(number * 10) / 10
const spread = numbers => {
  const sorted = Float64Array.from(numbers).sort()
  const at = part => rounded(sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * part))])
  return { count: sorted.length, median: at(0.5), p99: at(0.99), greatest: at(1) }
}

/**
 * Whether one new copy of each document, after all have left, has all that they had. A server may tell a copy
 * that it is in sync before it has read the document from the disk, so the rest has some time to come.
 */
const isAllRead = async (rooms, contents) => {
  const readers = rooms.map(room => {
    const doc = new Y.Doc()
    doc.getText('text')
    return { doc, provider: new WebsocketProvider(url, room.name, doc, { WebSocketPolyfill: Line, disableBc: true }) }
  })
  await until('new copies are there', () => readers.every(each => each.provider.synced))
  let missing = readers.map((each, index) => [each.doc, contents[index]])
  for (let end = Date.now() + patience * 1000; Date.now() < end;) {
    missing = missing.filter(([doc, content]) => content !== undefined && contentOf(doc) !== content)
    if (missing.length === 0) break
    await wait(500)
  }
  readers.forEach(each => { each.provider.destroy(); each.doc.destroy() })
  return missing.length === 0
}

const run = async () => {
  const rooms = Array.from({ length: documents }, (_each, index) => new Room(`crowd-${index + 1}`))
  await counts() // It fails at once where no server is.
  await isAllRead(rooms, []) // What a server makes once and keeps is there now.
  const before = await countsAtRest()
  const started = usage(before.pid)
  let peak = started.resident
  const watch = setInterval(() => { peak = Math.max(peak, usage(before.pid).resident) }, 5000)
  const start = performance.now()
  for (let index = 0; index < clients; index++) new Person(rooms[index % documents])
  const people = rooms.flatMap(each => each.people)
  await until('all are connected', () => people.every(each => each.provider.synced))
  const connected = performance.now() - start
  const opened = usage(before.pid)
  openings.length = 0
  people.forEach(each => each.live())
  const stops = monitorEventLoopDelay({ resolution: 1 })
  stops.enable()
  await wait(seconds * 1000)
  stops.disable()
  const typed = usage(before.pid)
  people.forEach(each => each.rest())
  const rested = performance.now()
  await until('all copies are equal', () => rooms.every(each => each.isEqual))
  const settled = performance.now() - rested
  const contents = rooms.map(each => each.people[0].content)
  const crowded = await counts()
  people.forEach(each => each.discard())
  lost.forEach((_timer, line) => line.end())
  await countsAtRest(before)
  const isKept = await isAllRead(rooms, contents)
  const after = await countsAtRest(before)
  clearInterval(watch)
  return {
    clients,
    documents,
    seconds,
    happened: tally,
    isKept,
    isBack: isBackAt(before, after),
    milliseconds: { allConnected: Math.round(connected), change: spread(arrivals), open: spread(openings), allEqual: Math.round(settled) },
    // This program has all the copies in one process, and stops too. What the server is not to blame for:
    ownStops: { median: rounded(stops.percentile(50) / 1e6 - 1), p99: rounded(stops.percentile(99) / 1e6 - 1), greatest: rounded(stops.max / 1e6 - 1) },
    processor: rounded((typed.processor - opened.processor) / seconds * 100),
    before,
    crowded,
    after,
    resident: { before: started.resident, most: peak }
  }
}

let url = options.url
let server
let folder
if (url === undefined) {
  folder = mkdtempSync(join(tmpdir(), 'crowd-'))
  server = spawn(process.execPath, ['--expose-gc', join(import.meta.dirname, 'server.mjs')], { env: { ...process.env, YPERSISTENCE: folder }, stdio: ['ignore', 'pipe', 'inherit'] })
  for await (const line of createInterface({ input: server.stdout })) {
    if (/^\d+$/.test(line)) { url = `ws://127.0.0.1:${line}`; break }
  }
}
try {
  const result = await run()
  console.log(JSON.stringify(result, null, 2))
  process.exitCode = result.isKept && result.isBack ? 0 : 1
} catch (error) {
  console.log(JSON.stringify({ error: error.message, stack: error.stack, happened: tally }, null, 2))
  process.exitCode = 1
} finally {
  if (server !== undefined) {
    server.kill()
    await once(server, 'exit')
    rmSync(folder, { recursive: true })
  }
}
process.exit()
