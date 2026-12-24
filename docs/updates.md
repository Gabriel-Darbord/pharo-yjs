# Updates

Copies of a document exchange updates: byte arrays that say what was added and
what was deleted.

```smalltalk
| here there |
here := YDocument new.
there := YDocument new.
here whenUpdatedDo: [ :event | there applyUpdate: event update ].
(here getText: 'text') add: 'Hello'.
(there getText: 'text') string. "'Hello'"
```

- `document asUpdate` holds the whole document.
- `document whenUpdatedDo: [ :event | event update ]` gives each change as it
  happens.
- `document applyUpdate: bytes` takes one. With `origin:`, the observers can
  tell where it came from. `event isNewFor: origin` answers whether you must send
  the update there all the same: it is so when something that had waited in the
  document came in with it.

Send only what is missing with a **state vector**, which says how much a copy
has from each client:

```smalltalk
| here there missing |
here := YDocument new.
there := YDocument new.
(here getText: 'text') add: 'Hello'.
missing := here asUpdateSince: there stateVectorBytes.
there applyUpdate: missing.
(there getText: 'text') string. "'Hello'"
```

## Two versions of the format

Version 1 is what every program with Yjs reads. Version 2 is smaller for large
documents. The messages with `V2` in their name use version 2. Nothing in the
bytes tells which version they are, so both sides have to agree. The network
protocol uses version 1.

## Without a document

The class side of `YUpdate` works on bytes, for a server or a program that only
stores them:

| Message | What it answers |
| --- | --- |
| `merge:` | one update for several |
| `difference:since:` | what somebody with this state vector does not have |
| `stateVectorOf:` | the state vector of what is in the update |
| `version1Of:`, `version2Of:` | the same update in the other version |
| `fromBytes:` | a `YUpdate` that can be inspected |

Merging without a document does not remove what was deleted. A document does it,
so load the update in one and write it again to make it as small as possible.

`YUpdateObfuscator` replaces the texts and the values by something else of the
same structure. Use it to send a document with a problem to somebody who should
not read it. As in Yjs, some things stay as they are, so look at them first:

- the names of the root types, such as `text` in `getText: 'text'`;
- the numbers of the clients;
- how much each client wrote and deleted, and where.

## Bytes from strangers

An update is read as a whole before the document is changed. Bad bytes give a
`YDecodeError`, and the document is as before. Bytes after the end of an update
are an error too.

Few bytes can ask for much. These limits give a `YLimitError`:

- `YUpdate class >> maximumStructs:` is the number of items in one update.
- `YValue class >> maximumDepth` is how deep values may be nested.

Handle `YError` to catch both. An update that waits for another one is kept in
the document until that one comes, and is part of what the document writes.
`document waitingUpdate` answers only what waits, or `nil`.
