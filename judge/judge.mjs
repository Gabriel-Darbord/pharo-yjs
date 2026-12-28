// The judge: Yjs behind a port of this computer.
//
//   node judge.mjs [port]
//
// It prints the port. Each line that it receives is a list of commands in JSON, and each line that it
// answers the list of their results. A command that fails answers {"error": ...}.

import { execFile } from 'node:child_process'
import { registerHooks } from 'node:module'
import { once } from 'node:events'
import net from 'node:net'
import { join } from 'node:path'
import * as Y from 'yjs'
import { WebSocketServer } from 'ws'
import { Copy, bytes } from './copy.mjs'

// The server of Yjs always loads the package that keeps documents on the disk, which has to be compiled.
// It is not used here, and an empty one stands for it.
registerHooks({
  resolve: (name, context, next) => name === 'y-leveldb'
    ? { url: 'data:text/javascript,export class LeveldbPersistence {}', shortCircuit: true }
    : next(name, context)
})

// Y.mergeUpdates sorts with a comparison that says "before" in both directions when garbage and an item
// have the same clock. The order then depends on the sort of V8, and Pharo does what V8 does up to Node 24.
// Later ones give other bytes, which would look like a mistake of Pharo.
const sorted = [0, 1, 2].sort((a, b) => a % 2 === b % 2 ? 0 : -1)
if (sorted.join() !== '2,1,0') {
  console.error(`Yjs writes other bytes with Node ${process.version}. Use Node 22 (from 22.15 on) or 24.`)
  process.exit(1)
}

const base64 = array => Buffer.from(array).toString('base64')

/** A crowd in a process of its own, see crowd.mjs. What it found is printed here too, so that a reader of the log has the numbers. */
const crowd = (_session, { url, clients, documents, seconds }) => new Promise((resolve, reject) => {
  const options = Object.entries({ url, clients, documents, seconds }).flatMap(([name, value]) => [`--${name}`, String(value)])
  execFile(process.execPath, [join(import.meta.dirname, 'crowd.mjs'), ...options], (_error, output, errors) => {
    console.log(output, errors)
    try { resolve(JSON.parse(output)) } catch { reject(new Error(`The crowd ended without a result: ${errors}`)) }
  })
})

const commands = {
  reset: (session, { copies }) => { session.copies.forEach(each => each.leave()); session.copies = copies.map(each => new Copy(each)); return true },
  add: (session, { copy }) => session.copies.push(new Copy(copy)),
  copy: (session, { index, message, with: argument }) => session.copies[index].do(message, argument),
  merge: (_session, { updates, version }) => base64((version === 1 ? Y.mergeUpdates : Y.mergeUpdatesV2)(updates.map(bytes))),
  since: (_session, { update, vector, version }) => base64((version === 1 ? Y.diffUpdate : Y.diffUpdateV2)(bytes(update), bytes(vector))),
  vectorOf: (_session, { update, version }) => base64((version === 1 ? Y.encodeStateVectorFromUpdate : Y.encodeStateVectorFromUpdateV2)(bytes(update))),
  convert: (_session, { update, version }) => base64((version === 1 ? Y.convertUpdateFormatV1ToV2 : Y.convertUpdateFormatV2ToV1)(bytes(update))),
  obfuscate: (_session, { update, version }) => base64((version === 1 ? Y.obfuscateUpdate : Y.obfuscateUpdateV2)(bytes(update))),
  serve: async session => {
    const { setupWSConnection } = await import('@y/websocket-server/utils')
    session.server = new WebSocketServer({ host: '127.0.0.1', port: 0 })
    session.server.on('connection', setupWSConnection)
    await once(session.server, 'listening')
    return session.server.address().port
  },
  stopServing: session => { session.server?.clients.forEach(each => each.terminate()); session.server?.close(); return true },
  crowd,
  versions: () => ({ node: process.version, yjs: '13.6.33' })
}

const run = async (session, command) => {
  try {
    return await commands[command.do](session, command) ?? null
  } catch (error) {
    return { error: String(error), stack: String(error.stack) }
  }
}

const server = net.createServer(socket => {
  const session = { copies: [] }
  let rest = []
  socket.setNoDelay(true)
  socket.on('error', () => {})
  socket.on('close', () => { commands.stopServing(session); session.copies.forEach(each => each.leave()) })
  let last = Promise.resolve()
  const answer = async line => {
    const results = []
    for (const each of JSON.parse(line)) results.push(await run(session, each))
    socket.write(JSON.stringify(results) + '\n')
  }
  socket.on('data', data => {
    let start = 0
    for (let end = data.indexOf(10); end >= 0; end = data.indexOf(10, start)) {
      const line = Buffer.concat([...rest, data.subarray(start, end)]).toString()
      rest = []
      start = end + 1
      last = last.then(() => answer(line))
    }
    rest.push(data.subarray(start))
  })
})

server.listen(Number(process.argv[2] ?? 0), '127.0.0.1', () => console.log(server.address().port))
