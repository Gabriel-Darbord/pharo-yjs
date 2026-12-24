// Real typing: the editing traces of Joseph Gentle and others, run by the unmodified Yjs.
//
//   node traces.mjs            downloads the traces and runs all of them
//   node traces.mjs download   only downloads them
//   node traces.mjs run NAME   runs one, in a process of its own
//
// It writes traces.json: the size and the SHA-256 of what Yjs writes for each trace, which has to be
// the same in Pharo, with the time and the memory that Yjs needed. YTrace in Pharo does the same:
// change both together.

import { createHash } from 'node:crypto'
import { execFileSync } from 'node:child_process'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { gunzipSync } from 'node:zlib'
import * as Y from 'yjs'

const commit = '762fa6c51605c88a05ebe5c4b9d4540caca30b97'
const folder = new URL('./traces/', import.meta.url)
const results = new URL('./traces.json', import.meta.url)
const files = JSON.parse(readFileSync(new URL('./traces.sha256.json', import.meta.url), 'utf8'))
const sha256 = bytes => createHash('sha256').update(bytes).digest('hex')

/** The traces are used from the disk when they are there, and are what they were when this was written. */
const download = async () => {
  mkdirSync(folder, { recursive: true })
  for (const [path, sum] of Object.entries(files)) {
    const file = new URL(path.split('/').at(-1), folder)
    if (!existsSync(file)) {
      const answer = await fetch(`https://raw.githubusercontent.com/josephg/editing-traces/${commit}/${path}`)
      if (!answer.ok) throw new Error(`${path}: ${answer.status}`)
      writeFileSync(file, Buffer.from(await answer.arrayBuffer()))
    }
    const found = sha256(readFileSync(file))
    if (found !== sum) throw new Error(`${path} is another file than it was: ${found}`)
  }
}

/** Traces count characters. Yjs counts UTF-16 units, which is the same while there is no character of two units. */
const edit = (text, [position, deleted, inserted]) => {
  if (deleted > 0) text.delete(position, deleted)
  if (inserted !== '') text.insert(position, inserted)
}

const newDocument = client => {
  const doc = new Y.Doc()
  doc.clientID = client
  return doc
}

const runSequential = ({ startContent, txns }) => {
  const doc = newDocument(1)
  const text = doc.getText('text')
  if (startContent) text.insert(0, startContent)
  for (const { patches } of txns) doc.transact(() => patches.forEach(patch => edit(text, patch)))
  return doc
}

/** Each writer has a copy, which gets the changes of the others when the trace says that they were there. */
const runConcurrent = ({ numAgents, txns }) => {
  const copies = Array.from({ length: numAgents }, (_each, index) => ({ doc: newDocument(index + 1), seen: new Set() }))
  const updates = []
  const bring = (copy, indexes) => {
    const missing = []
    const waiting = [...indexes]
    while (waiting.length > 0) {
      const index = waiting.pop()
      if (copy.seen.has(index)) continue
      copy.seen.add(index)
      missing.push(index)
      waiting.push(...txns[index].parents)
    }
    missing.sort((a, b) => a - b).forEach(index => Y.applyUpdate(copy.doc, updates[index]))
  }
  txns.forEach(({ agent, parents, patches }, index) => {
    const copy = copies[agent]
    bring(copy, parents)
    const keep = update => { updates[index] = update }
    copy.doc.on('update', keep)
    copy.doc.transact(() => patches.forEach(patch => edit(copy.doc.getText('text'), patch)))
    copy.doc.off('update', keep)
    updates[index] ??= new Uint8Array([0, 0])
    copy.seen.add(index)
  })
  copies.forEach(copy => bring(copy, txns.keys()))
  return copies[0].doc
}

const milliseconds = block => {
  const start = performance.now()
  const result = block()
  return [Math.round(performance.now() - start), result]
}

const run = name => {
  const trace = JSON.parse(gunzipSync(readFileSync(new URL(`${name}.json.gz`, folder))))
  const concurrent = trace.kind === 'concurrent'
  global.gc()
  const before = process.memoryUsage().heapUsed
  const [edited, doc] = milliseconds(() => (concurrent ? runConcurrent : runSequential)(trace))
  global.gc()
  const memory = process.memoryUsage().heapUsed - before
  if (doc.getText('text').toString() !== trace.endContent) throw new Error(`${name} ends in another text`)
  const [written, update] = milliseconds(() => Y.encodeStateAsUpdate(doc))
  const updateV2 = Y.encodeStateAsUpdateV2(doc)
  const [read, copy] = milliseconds(() => { const copy = new Y.Doc(); copy.getText('text'); Y.applyUpdate(copy, update); return copy })
  if (copy.getText('text').toString() !== trace.endContent) throw new Error(`${name} is read as another text`)
  return {
    kind: concurrent ? 'concurrent' : 'sequential',
    transactions: trace.txns.length,
    characters: [...trace.endContent].length,
    bytes: update.length,
    sha256: sha256(update),
    bytesV2: updateV2.length,
    sha256V2: sha256(updateV2),
    milliseconds: { edit: edited, write: written, read },
    ...(concurrent ? {} : { memory })
  }
}

if (process.argv[2] === 'run') {
  console.log(JSON.stringify(run(process.argv[3])))
} else {
  await download()
  if (process.argv[2] !== 'download') {
    const names = Object.keys(files).map(path => path.split('/').at(-1).replace('.json.gz', ''))
    const all = {}
    for (const name of names) {
      all[name] = JSON.parse(execFileSync(process.execPath, ['--expose-gc', import.meta.filename, 'run', name], { encoding: 'utf8', maxBuffer: 1e9 }))
      console.log(name, JSON.stringify(all[name]))
    }
    writeFileSync(results, JSON.stringify({ node: process.version, yjs: '13.6.33', commit, traces: all }, null, 2) + '\n')
  }
}
