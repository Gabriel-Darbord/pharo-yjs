// The unmodified server of @y/websocket-server, with a page that tells what it holds, for crowd.mjs.
//
//   YPERSISTENCE=folder node --expose-gc server.mjs [port]
//
// It prints its port in a line of its own. The connections and the documents are the business of the package. This only answers
// /counts, as YServerCounts in Pharo does.

import http from 'node:http'
import { setupWSConnection } from '@y/websocket-server/utils'
import { WebSocketServer } from 'ws'

const counts = () => {
  global.gc()
  const { heapUsed, external } = process.memoryUsage()
  const held = process.getActiveResourcesInfo()
  return {
    pid: process.pid,
    timers: held.filter(each => each === 'Timeout').length,
    sockets: held.filter(each => each === 'TCPSocketWrap').length,
    memory: heapUsed + external
  }
}

const server = http.createServer((request, response) => {
  response.writeHead(200, { 'Content-Type': 'application/json', Connection: 'close' })
  response.end(request.url === '/counts' ? JSON.stringify(counts()) : '{}')
})
new WebSocketServer({ server }).on('connection', setupWSConnection)
server.listen(Number(process.argv[2] ?? 0), '127.0.0.1', () => console.log(server.address().port))
