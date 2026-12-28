# Yjs for Pharo

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-yjs/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-yjs/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

Several people and programs edit the same document at the same time, some in
Pharo and some in a browser. Each one changes its own copy, also without a
network. When the changes have gone round, all the copies are the same. No
server decides who was right.

This library speaks the format of [Yjs](https://github.com/yjs/yjs), which many
web editors use. So a Pharo image can be one of the editors, the server between
the browsers, or a program that reads and writes the documents of an
application that already uses Yjs. It is written in Pharo and needs no
JavaScript to run.

It follows Yjs 13.6.33, `y-protocols` 1.0.7 and `y-websocket` 3.1.0.

## An example

Two copies are changed at the same time, and then exchange their updates:

```smalltalk
| here there |
here := YDocument new.
there := YDocument new.
(here getText: 'text') add: 'Hello world'.
there applyUpdate: here asUpdate.

(here getText: 'text') insert: 'big ' at: 7.
(there getText: 'text') add: '!'.

here applyUpdate: there asUpdate.
there applyUpdate: here asUpdate.
(here getText: 'text') string. "'Hello big world!'"
(there getText: 'text') string. "'Hello big world!'"
```

`YNotepad example` opens a text in a window of Pharo and the same text in a web
page, for you to type in both.

## Load

```st
Metacello new
	baseline: 'Yjs';
	repository: 'github://Gabriel-Darbord/pharo-yjs:main/src';
	load.
```

This loads the documents, and what the inspector shows of them. For more, send
`load:` with the names of the groups in place of `load`:

- `Core`: the documents and the shared types. It depends on nothing outside of
  Pharo.
- `Tools`: the panes of the inspector.
- `Network`: the client and the server. It also loads the WebSockets of
  [Zinc](https://github.com/svenvc/zinc).
- `Examples`: the notepad.
- `Tests`: the tests of `Core` and `Tools`. `NetworkTests` has those of
  `Network` and `Examples`.
- `Judge`: the comparison with the Yjs of npm. Only this group needs Node.
- `default`: `Core` and `Tools`.

## Documentation

- [Documents and shared types](docs/documents.md): maps, lists, texts and XML,
  transactions, events, undo, cursors and snapshots.
- [Who wrote and who removed a text](docs/authors.md): labels that every copy
  can read, and a comparison of two revisions.
- [What "become the same" means](docs/convergence.md): what is promised, and
  what is not.
- [Values and text](docs/values.md): what a document can hold, and how
  JavaScript and Pharo count characters.
- [Updates](docs/updates.md): work with the bytes, with and without a document.
- [Client, server and files](docs/network.md): connect images and browsers, and
  what the server protects against.
- [Inspector and notepad](docs/tools.md): look at a document and its history.
- [How it is checked](docs/checks.md): the tests, the comparison with Yjs, and
  how to run them.
- [Time and memory](docs/performance.md): beside Yjs in Node, with texts that
  people really wrote, what the network costs, and an hour with a thousand
  clients.
- [Changelog](CHANGELOG.md)

## What it does not cover

- Yjs 14, whose format is still in development.
- `y-webrtc`, `y-indexeddb` and other providers. There is a client and a server
  for `y-websocket`, and a folder of files. For other ways to send bytes there
  is `YPeer`.
- An editor for formatted text in Pharo. The documents hold the formatting, but
  the notepad shows plain text.
- Encryption and accounts. The server can ask your code who may have which
  document. Put a proxy with TLS before it when it leaves your computer.
- Proof of who wrote something. `YPermanentUserData` reads and writes the labels
  of `PermanentUserData`, which Yjs calls an experiment. A label is what somebody
  wrote into the document, and everybody with the document can read it. It is off
  until you [turn it on](docs/authors.md). `YHistory` is something else: it is only
  in Pharo, and tells one copy when a change came and from where.

## Is this what you need?

[Croquet](https://github.com/Croquet64SDK/jasmine) and its relatives have
another idea: every image runs the same computation, and a small server gives
all of them the same events in the same order. That is better when the *program*
is shared, such as a game, a simulation or a world with objects that move by
themselves, and when all the people are online.

Yjs is better when *data* is shared: a text, a list, a drawing. People can work
without a network and meet later, and programs in different languages take part.

## Licence

MIT, see [LICENSE](LICENSE). Much of the code follows that of Yjs, lib0,
y-protocols and y-websocket by Kevin Jahns. They have the MIT licence too, and
their notices are in [licenses](licenses).
