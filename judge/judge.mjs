// The judge: Yjs behind a port of this computer.
//
//   node judge.mjs [port]
//
// It prints the port. Each line that it receives is a list of commands in JSON, and each line that it
// answers the list of their results. A command that fails answers {"error": ...}.

import net from 'node:net'
import * as Y from 'yjs'
import { Copy, bytes } from './copy.mjs'

const base64 = array => Buffer.from(array).toString('base64')

const commands = {
  reset: (session, { copies }) => { session.copies = copies.map(each => new Copy(each)); return true },
  copy: (session, { index, message, with: argument }) => session.copies[index][message](argument),
  merge: (_session, { updates, version }) => base64((version === 1 ? Y.mergeUpdates : Y.mergeUpdatesV2)(updates.map(bytes))),
  since: (_session, { update, vector, version }) => base64((version === 1 ? Y.diffUpdate : Y.diffUpdateV2)(bytes(update), bytes(vector))),
  vectorOf: (_session, { update, version }) => base64((version === 1 ? Y.encodeStateVectorFromUpdate : Y.encodeStateVectorFromUpdateV2)(bytes(update))),
  convert: (_session, { update, version }) => base64((version === 1 ? Y.convertUpdateFormatV1ToV2 : Y.convertUpdateFormatV2ToV1)(bytes(update))),
  obfuscate: (_session, { update, version }) => base64((version === 1 ? Y.obfuscateUpdate : Y.obfuscateUpdateV2)(bytes(update))),
  versions: () => ({ node: process.version, yjs: '13.6.33' })
}

const run = (session, command) => {
  try {
    return commands[command.do](session, command) ?? null
  } catch (error) {
    return { error: String(error), stack: String(error.stack) }
  }
}

const server = net.createServer(socket => {
  const session = { copies: [] }
  let rest = []
  socket.setNoDelay(true)
  socket.on('error', () => {})
  socket.on('data', data => {
    let start = 0
    for (let end = data.indexOf(10); end >= 0; end = data.indexOf(10, start)) {
      const line = Buffer.concat([...rest, data.subarray(start, end)]).toString()
      rest = []
      start = end + 1
      socket.write(JSON.stringify(JSON.parse(line).map(each => run(session, each))) + '\n')
    }
    rest.push(data.subarray(start))
  })
})

server.listen(Number(process.argv[2] ?? 0), '127.0.0.1', () => console.log(server.address().port))
