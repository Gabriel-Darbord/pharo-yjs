# Changelog

## Unreleased

- Read and write the updates of Yjs, in the versions 1 and 2 of the format, with
  state vectors, deleted sets, snapshots and relative positions.
- Shared maps, lists, texts with formatting, and XML, which answer to the usual
  messages of collections in Pharo.
- Transactions, and events that tell what changed.
- Merge, compare and hide the content of updates without a document.
- Undo and redo the changes of one origin.
- Labels for who wrote and who removed a text, in the format of
  `PermanentUserData` of Yjs. They are off until you ask for them.
- Compare two revisions of a text, with who made each change and how that is
  known.
- A client and a server for `y-websocket`, with awareness, limits, and documents
  that are kept in a folder.
- Panes of the inspector for a document, its shared types, its history, and a
  comparison of two revisions.
- A notepad: one text in a window of Pharo and in a web page.
- A comparison with the unmodified Yjs in Node, with random programs, long
  sessions over the network and recordings of real typing.
- The server serves as many clients as `maximumConnections` says, refuses one more,
  and goes on when the system has no place for a connection. When all places are
  taken, a client that fell asleep gives its place to one that comes, and the
  server tells how many it refused.
- With a thousand clients, the server needs a third less of the processor, and
  hardly ever stops for a moment. A test sends it such a crowd, and sends the same
  one to the server of `@y/websocket-server`.
- Large documents open three to five times as fast over the network.
- A connection no longer keeps buffers as large as the largest document that went
  through it. With a thousand clients and large documents, the server needs half the
  memory.
- A measure of what the network costs, in time and in memory.
