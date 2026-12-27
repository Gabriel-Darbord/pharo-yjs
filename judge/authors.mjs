// What PermanentUserData of the unmodified Yjs tells, and what it does not.
//
//   node authors.mjs            downloads the tests of Yjs, runs them, and checks each claim below
//
// docs/authors.md says these things to the reader, and YPermanentUserDataTest in Pharo has the same cases:
// change them together. All labels and texts are invented.

import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { registerHooks } from 'node:module'
import * as Y from 'yjs'
import { Awareness } from 'y-protocols/awareness'

/** PermanentUserData writes in callbacks of setTimeout. Those that were asked for before this one run before it. */
const settle = () => new Promise(resolve => setTimeout(resolve, 10))

const newDocument = (client, options) => {
  const doc = new Y.Doc(options)
  doc.clientID = client
  return doc
}

const sync = (from, to) => Y.applyUpdate(to, Y.encodeStateAsUpdate(from, Y.encodeStateVector(to)), 'network')
const load = (client, doc, options) => {
  const copy = newDocument(client, options)
  Y.applyUpdate(copy, Y.encodeStateAsUpdate(doc))
  return copy
}

const inserter = (users, client) => users.getUserByClientId(client)
const deleter = (users, client, clock) => users.getUserByDeletedId(Y.createID(client, clock))
const idsOf = doc => doc.getMap('users').toJSON()

/** Two people who work offline: 1 is 'user a' and 2 is 'user b', as in the test of Yjs. */
const twoPeople = async (labels = ['user a', 'user b']) => {
  const docs = [newDocument(1), newDocument(2)]
  const users = docs.map(doc => new Y.PermanentUserData(doc))
  users.forEach((each, index) => each.setUserMapping(docs[index], index + 1, labels[index]))
  await settle()
  return { docs, users }
}

const claims = {
  'the example of Yjs: every edited ID has its label, on both sides and for one who comes late': async () => {
    const { docs, users } = await twoPeople()
    // The clocks before belong to the mapping, which is data of the document as any other.
    const start = docs.map((doc, index) => Y.getState(doc.store, index + 1))
    docs[0].getText().insert(0, 'xhi')
    docs[0].getText().delete(0, 1)
    docs[1].getText().insert(0, 'hxxi')
    docs[1].getText().delete(1, 2)
    await settle()
    sync(docs[0], docs[1])
    sync(docs[1], docs[0])
    await settle()
    const late = load(3, docs[0])
    const reader = new Y.PermanentUserData(late)
    assert.equal(docs[0].getText().toString(), docs[1].getText().toString())
    for (const each of [...users, reader]) {
      assert.equal(inserter(each, 1), 'user a')
      assert.equal(inserter(each, 2), 'user b')
      assert.deepEqual([0, 1, 2].map(n => deleter(each, 1, start[0] + n)), ['user a', null, null])
      assert.deepEqual([0, 1, 2, 3].map(n => deleter(each, 2, start[1] + n)), [null, 'user b', 'user b', null])
    }
    // Reading alone writes nothing. A mapping does, and its label has two clients then.
    const before = Y.encodeStateAsUpdate(late)
    await settle()
    assert.deepEqual(Y.encodeStateAsUpdate(late), before)
    reader.setUserMapping(late, 3, 'user a')
    await settle()
    assert.deepEqual(idsOf(late)['user a'].ids, [1, 3])
    assert.equal(inserter(reader, 3), 'user a')
  },

  'before the callbacks ran, a deletion has no label': async () => {
    const { docs, users } = await twoPeople()
    const clock = Y.getState(docs[0].store, 1)
    docs[0].getText().insert(0, 'x')
    docs[0].getText().delete(0, 1)
    assert.equal(deleter(users[0], 1, clock), null)
    const early = new Y.PermanentUserData(load(3, docs[0]))
    await settle()
    assert.equal(deleter(users[0], 1, clock), 'user a')
    assert.equal(deleter(early, 1, clock), null)
  },

  'who receives a deletion does not record it': async () => {
    const { docs, users } = await twoPeople()
    const clock = Y.getState(docs[0].store, 1)
    docs[0].getText().insert(0, 'abc')
    sync(docs[0], docs[1])
    docs[0].getText().delete(1, 1)
    await settle()
    sync(docs[0], docs[1])
    await settle()
    assert.equal(deleter(users[1], 1, clock + 1), 'user a')
    assert.deepEqual(idsOf(docs[1])['user b'].ds, [])
  },

  'a client ID is no label, and the origin, the awareness and the time do not travel in an update': async () => {
    const { docs } = await twoPeople()
    const awareness = new Awareness(docs[0])
    awareness.setLocalStateField('user', { name: 'Invented Name' })
    const origins = []
    docs[1].on('afterTransaction', transaction => origins.push(transaction.origin))
    docs[0].transact(() => docs[0].getText().insert(0, 'abc'), 'keyboard')
    const update = Y.encodeStateAsUpdate(docs[0])
    Y.applyUpdate(docs[1], update, 'network')
    assert.deepEqual(origins, ['network'])
    const text = Buffer.from(update).toString('latin1')
    assert.ok(text.includes('user a'))
    assert.ok(!text.includes('Invented Name') && !text.includes('keyboard'))
    awareness.destroy()
    // The same person with a new client ID, who has not told a label for it, is unknown.
    const again = load(4, docs[0])
    again.getText().insert(0, 'z')
    assert.equal(inserter(new Y.PermanentUserData(again), 4), null)
  },

  'two labels deleted the same text: each side names the one that it heard of first': async () => {
    const { docs, users } = await twoPeople()
    const clock = Y.getState(docs[0].store, 1)
    docs[0].getText().insert(0, 'abc')
    sync(docs[0], docs[1])
    sync(docs[1], docs[0])
    docs.forEach(doc => doc.getText().delete(1, 1))
    await settle()
    sync(docs[0], docs[1])
    sync(docs[1], docs[0])
    await settle()
    const recorded = idsOf(docs[0])
    assert.deepEqual(idsOf(docs[1]), recorded)
    assert.equal(recorded['user a'].ds.length + recorded['user b'].ds.length, 2)
    // The documents are the same, the answers are not: the order of `dss` decides, and it is not replicated.
    assert.deepEqual(users.map(each => deleter(each, 1, clock + 1)), ['user a', 'user b'])
  },

  'one client ID under two labels: the label that arrived last wins, so two copies can differ': async () => {
    const docs = [newDocument(1), newDocument(2)]
    const users = docs.map(doc => new Y.PermanentUserData(doc))
    users[0].setUserMapping(docs[0], 7, 'user a')
    users[1].setUserMapping(docs[1], 7, 'user b')
    await settle()
    sync(docs[0], docs[1])
    sync(docs[1], docs[0])
    await settle()
    assert.deepEqual(idsOf(docs[0]), idsOf(docs[1]))
    assert.deepEqual(users.map(each => inserter(each, 7)), ['user b', 'user a'])
  },

  'one label written at the same time on two clients: one record wins, and the deletions of the other lose their label': async () => {
    const { docs, users } = await twoPeople(['user a', 'user a'])
    const clocks = docs.map((doc, index) => Y.getState(doc.store, index + 1))
    docs.forEach((doc, index) => {
      doc.getText().insert(0, `text ${index}`)
      doc.getText().delete(0, 1)
    })
    await settle()
    assert.equal(deleter(users[0], 1, clocks[0]), 'user a')
    sync(docs[0], docs[1])
    sync(docs[1], docs[0])
    await settle()
    sync(docs[0], docs[1])
    sync(docs[1], docs[0])
    await settle()
    const reader = new Y.PermanentUserData(load(3, docs[0]))
    // The client IDs are written again into the record that won. Everyone who had the other label writes them.
    assert.deepEqual([...new Set(idsOf(docs[0])['user a'].ids)].sort(), [1, 2])
    for (const each of [...users, reader]) {
      assert.equal(inserter(each, 1), 'user a')
      assert.equal(inserter(each, 2), 'user a')
      assert.equal(deleter(each, 2, clocks[1]), 'user a')
      // The observer of the constructor forgot them before the callback could write them again.
      assert.equal(deleter(each, 1, clocks[0]), null)
    }
    // What is deleted from now on goes into the record that won.
    docs[0].getText().delete(0, 1)
    await settle()
    sync(docs[0], docs[1])
    assert.deepEqual(idsOf(docs[1])['user a'].ds.length, idsOf(docs[0])['user a'].ds.length)
  },

  'a deletion that waits while the record of its label is replaced fails in Yjs, and gets no label': async () => {
    const { docs, users } = await twoPeople(['user a', 'user a'])
    const clock = Y.getState(docs[0].store, 1)
    docs[0].getText().insert(0, 'abc')
    await settle()
    const errors = []
    const note = error => errors.push(error)
    process.on('uncaughtException', note)
    // Client 2 has the higher number, so its record replaces that of client 1.
    docs[0].getText().delete(0, 1)
    sync(docs[1], docs[0])
    await settle()
    process.off('uncaughtException', note)
    assert.deepEqual(errors.map(each => each.constructor), [TypeError])
    assert.equal(deleter(users[0], 1, clock), null)
  },

  'the deletion of a record that arrives before the record that replaced it fails in Yjs': async () => {
    const { docs, users } = await twoPeople(['user a', 'user a'])
    const updates = []
    docs[1].on('update', update => updates.push(update))
    docs[0].getText().insert(0, 'abc')
    // Client 2 deletes the record of client 1, because its own one wins. Client 1 does not have that one yet.
    sync(docs[0], docs[1])
    const errors = []
    const note = error => errors.push(error)
    process.on('uncaughtException', note)
    assert.throws(() => updates.forEach(each => Y.applyUpdate(docs[0], each)), TypeError)
    // The callbacks that would write the client IDs and the deletions again find no record either.
    await settle()
    process.off('uncaughtException', note)
    assert.deepEqual(errors.map(each => each.constructor), [TypeError, TypeError])
    assert.deepEqual(idsOf(docs[0]), {})
    // The text is right. The user data still tells what it knew.
    assert.equal(docs[0].getText().toString(), 'abc')
    assert.equal(inserter(users[0], 1), 'user a')
  },

  'the filter decides which local deletions are recorded': async () => {
    const doc = newDocument(1)
    const users = new Y.PermanentUserData(doc)
    users.setUserMapping(doc, 1, 'user a', { filter: transaction => transaction.origin !== 'cleaning' })
    const clock = Y.getState(doc.store, 1)
    doc.getText().insert(0, 'abc')
    doc.transact(() => doc.getText().delete(0, 1), 'cleaning')
    doc.transact(() => doc.getText().delete(0, 1), 'typing')
    await settle()
    assert.deepEqual([0, 1, 2].map(n => deleter(users, 1, clock + n)), [null, 'user a', null])
  },

  'an undone deletion keeps its label, and the text that came back is new text of who undid it': async () => {
    const { docs, users } = await twoPeople()
    const clock = Y.getState(docs[0].store, 1)
    docs[0].getText().insert(0, 'abc')
    sync(docs[0], docs[1])
    const manager = new Y.UndoManager(docs[1].getText())
    docs[1].getText().delete(1, 1)
    await settle()
    manager.undo()
    await settle()
    assert.equal(docs[1].getText().toString(), 'abc')
    assert.equal(deleter(users[1], 1, clock + 1), 'user b')
    const authors = docs[1].getText().toDelta(Y.snapshot(docs[1]), Y.emptySnapshot, (type, id) => ({ type, user: inserter(users[1], id.client) }))
    assert.deepEqual(authors.map(each => [each.insert, each.attributes.ychange.user]), [['a', 'user a'], ['b', 'user b'], ['c', 'user a']])
  },

  'collected text keeps its ID and its label, and is lost': async () => {
    const { docs, users } = await twoPeople()
    const clock = Y.getState(docs[0].store, 1)
    docs[0].getText().insert(0, 'secret')
    docs[0].getText().delete(0, 6)
    await settle()
    assert.equal(deleter(users[0], 1, clock), 'user a')
    assert.throws(() => Y.createDocFromSnapshot(docs[0], Y.snapshot(docs[0])), /Garbage-collection must be disabled/)
    assert.ok(!Buffer.from(Y.encodeStateAsUpdate(docs[0])).toString('latin1').includes('secret'))
  }
}

const commit = '9ea3a4fb57b814292ce18dfd13c4f422e44e6c5c'
const sums = JSON.parse(readFileSync(new URL('./upstream.sha256.json', import.meta.url), 'utf8'))
const folder = new URL('./upstream/', import.meta.url)

/** The tests of Yjs are not in its package. They are used from the disk when they are there. */
const download = async () => {
  mkdirSync(folder, { recursive: true })
  for (const [path, sum] of Object.entries(sums)) {
    const file = new URL(path.split('/').at(-1), folder)
    if (!existsSync(file)) {
      const answer = await fetch(`https://raw.githubusercontent.com/yjs/yjs/${commit}/${path}`)
      if (!answer.ok) throw new Error(`${path}: ${answer.status}`)
      writeFileSync(file, Buffer.from(await answer.arrayBuffer()))
    }
    const found = createHash('sha256').update(readFileSync(file)).digest('hex')
    if (found !== sum) throw new Error(`${path} is another file than it was: ${found}`)
  }
}

/** Run the tests of Yjs as they are, with the source in its package. What they load has to use that source too. */
const runUpstream = async () => {
  const source = new URL('./node_modules/yjs/', import.meta.url)
  registerHooks({
    resolve: (name, context, next) => {
      if (name === 'yjs') return { url: new URL('src/index.js', source).href, shortCircuit: true }
      if (name.startsWith('.') && context.parentURL?.startsWith(folder.href)) {
        return { url: new URL(name, new URL('tests/', source)).href, shortCircuit: true }
      }
      return next(name, context)
    }
  })
  const { runTests } = await import('lib0/testing')
  const { testPermanentUserData } = await import(new URL('encoding.tests.js', folder))
  const snapshot = await import(new URL('snapshot.tests.js', folder))
  assert.equal(Object.keys(snapshot).length, 12)
  assert.ok(await runTests({ snapshot, encoding: { testPermanentUserData } }))
}

await download()
await runUpstream()
for (const [claim, check] of Object.entries(claims)) {
  await check()
  console.log(`true: ${claim}`)
}
