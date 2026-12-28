// Files of other repositories that a check needs, for traces.mjs and authors.mjs.

import { createHash } from 'node:crypto'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { setTimeout as wait } from 'node:timers/promises'

const patience = [1, 2, 4, 8, 16, 32, 64] // seconds before each new try

/** Whether the server may have another answer a moment later: it is down, busy, or counts how often we ask. */
const isForNow = status => status >= 500 || status === 408 || status === 429

/** Answer the bytes at an address. A server that is down for a moment is asked again, and a file that is not there is an error at once. */
export const bytesAt = async (address, waits = patience) => {
  for (let tries = 0; ; tries++) {
    let problem
    try {
      const answer = await fetch(address, { signal: AbortSignal.timeout(60000) })
      if (answer.ok) return Buffer.from(await answer.arrayBuffer())
      problem = new Error(`${address}: ${answer.status}`)
      if (!isForNow(answer.status)) tries = waits.length
    } catch (error) {
      problem = new Error(`${address}: ${error.cause?.message ?? error.message}`)
    }
    if (tries >= waits.length) throw problem
    console.error(`${problem.message}. The next try is in ${waits[tries]} seconds.`)
    await wait(waits[tries] * 1000)
  }
}

/** Bring files into a folder. `sums` has the SHA-256 of each one by its path. They are used from the disk when they are there, and are what they were when their sums were written. */
export const download = async (address, sums, folder) => {
  mkdirSync(folder, { recursive: true })
  for (const [path, sum] of Object.entries(sums)) {
    const file = new URL(path.split('/').at(-1), folder)
    if (!existsSync(file)) writeFileSync(file, await bytesAt(address + path))
    const found = createHash('sha256').update(readFileSync(file)).digest('hex')
    if (found !== sum) throw new Error(`${path} is another file than it was: ${found}`)
  }
}
