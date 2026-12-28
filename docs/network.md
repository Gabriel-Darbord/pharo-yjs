# Client, server and files

Load the group `Network` for this page.

## Server

```st
YServer new
	folder: 'documents' asFileReference;
	start
```

The server listens on port 1234 of this computer. The path of the address is the
name of the document, so `ws://localhost:1234/notes` is for the document
`notes`. In a web page, the unmodified `y-websocket` connects to it:

```js
const document = new Y.Doc()
new WebsocketProvider('ws://localhost:1234', 'notes', document)
```

`documentNamed:` answers a document that people are editing, so that the program
of the server can read and change it. Read it in `critical:`, see
[several processes](documents.md#several-processes).

A transaction or an observer of one document may ask the server for another one,
with `documentNamed:`, `awarenessNamed:`, `names` or `release:`. The clients of
the first document wait until it ends. Two processes that each hold a document
and ask for that of the other wait for ever, so always take several documents in
the same order.

## Client

```smalltalk
| server document client |
server := YServer new port: 0; start.
document := YDocument new.
client := YClient document: document url: server url name: 'notes'.
client connect; waitUntilSynced.
(document getText: 'text') add: 'Hello'.
client disconnect.
server stop
```

The client works with `YServer`, and with the server of
`@y/websocket-server`. When the connection breaks it tries again, and waits longer
each time. The document can be changed all the time.

`whenStatusChangedDo:`, `whenSyncedDo:` and `whenRefusedDo:` tell what happens.
`queryAt:put:` adds something to the address, such as a token that the server
wants to see.

## Who is here

`client awareness` holds a small state for each person: a name, a colour, a
cursor. It is not part of the document, and it is gone when the person is.

```smalltalk
| document awareness |
document := YDocument new.
awareness := YAwareness on: document.
awareness localStateAt: 'user' put: { 'name' -> 'Ada' } asDictionary.
awareness states size. "1"
```

Editors in web pages often look for `user`, with `name` and `color`, and for
`cursor`. Everybody can write what they want in their state, so do not use it to
decide what somebody may do.

A client whose connection was cut forgets who was here. When it is back, it sees
each of the others when they next tell their state: at once when they change it,
and otherwise within about 20 seconds. `y-websocket` does the same.

## What the server protects against

| What | At first | Change it with |
| --- | --- | --- |
| Who can reach it | only programs on this computer | `address:` |
| Which web pages may connect | only pages from this computer | `origins:` |
| Who may have which document | everybody who reaches it | `accept:` |
| Size of a message | 16 MB | `maximumMessageSize:` |
| Size of a document | 64 MB | `maximumDocumentSize:` |
| How many may be connected | 1 024 | `maximumConnections:` |

`accept:` gets the request and the name of the document:

```smalltalk
| server |
server := YServer new.
server accept: [ :request :name |
	(request uri queryAt: 'token' ifAbsent: [ '' ]) = 'the secret' ]
```

The size of a document is the one after the change, as `asUpdate` writes it. A
small message can make a document much larger, because a deletion in the middle
of a text cuts it in pieces. A change that makes a document smaller is accepted,
also when the document is too large. What is deleted does not count, unless the
document of the server may keep it: because it does not collect, has a
`collectFilter:`, or has a `YUndoManager`. Then all that a change deletes counts.
The server cannot know then how the document will be stored exactly, and counts
the most that it can take. So a change may be refused a little before the limit.

A connection that asks for too much is closed, and the others go on. So is one
that is too slow to read what it gets, and one that says nothing any more.

One connection more than `maximumConnections` gets the answer 503. The next one is
served again when somebody has left. The server tells `whenErrorDo:` how many it
refused, once every few seconds. It makes the room that so many connections need in
the virtual machine, and more when other code takes it.

Each connection is an open file for the system, and each document in a folder may
be one more. Many systems allow a program only 1 024 of them, or 256. Raise that
limit before Pharo starts, for example with `ulimit -n 4096` in the same shell.
When there are too few, the server tells it to `whenErrorDo:`, keeps those who are
connected, and lets others in again when there is a free one.

Nobody waits for a slow client. What its network does not take at once waits in the
memory of the server, and when that is more than four messages of the maximum
size, the connection is closed. The others get their messages meanwhile. A client
that falls asleep or loses its network without a word is asked after a while
whether it is there. When it does not answer, its connection ends too.

Such a client often comes back before that, with a new connection, and then has two
of them for a while. So when all places are taken, a connection that was asked and
did not answer within two seconds gives its place to the one that comes.

There is no TLS and no list of users. Before other computers can connect, put a
proxy with TLS before the server, and use `accept:`.

| Code | Why the server closed the connection |
| --- | --- |
| 1001 | the server stops |
| 1011 | the server failed, see `whenErrorDo:` |
| 4400 | the message was not understood |
| 4403 | `accept:` said no |
| 4413 | the message or the document is too large |

A page from a site that may not connect gets the answer 403, and no connection.

A client does not try again after a code from 4400 to 4499, as `y-websocket`
does.

## Files

`YDocumentFolder` keeps each document in a file, and the server uses one when it
has a `folder`. Without one, the documents are in the memory of the image, and
are lost when it ends.

- Each change is written at once, at the end of the file. A file that has grown
  is written anew, in one piece.
- An update that waits for another one is in the file too.
- When the computer stops while something is written, only that last change is
  lost.
- When a part of a file is damaged, the rest is read, and the file as it was is
  kept with the ending `.damaged`.
- Only one image may use a folder at a time.

A document that nobody uses leaves the memory of the server, and stays in its
file.

These files are for this library. To give a document to another program, write
`document asUpdate` in a file.

## Other ways to send bytes

`YPeer` has the protocol without a network. Give it a block that sends bytes, and
give it the bytes that come:

```smalltalk
| here there left right |
here := YDocument new.
there := YDocument new.
(here getText: 'text') add: 'Hello'.
left := YPeer on: here sending: [ :bytes | right receive: bytes ].
right := YPeer on: there sending: [ :bytes | left receive: bytes ].
right sendStateVector.
(there getText: 'text') string. "'Hello'"
```
