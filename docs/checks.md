# How it is checked

Yjs is the judge. There is no written standard for its format, so a copy in Pharo
is right when it does what the unmodified package from npm does.

## The tests

Load the groups `Tests` and `NetworkTests`, and run the tests as always. They
need no Node and no network, except connections inside of the computer.

The tests of Yjs have their counterparts here, in the package `Yjs-Tests`. The
comment of each class names the file that it follows. `YCompatibilityTest` reads
the documents that Yjs 13.2 wrote. These tests of Yjs have none:

| Test of Yjs | Why |
| --- | --- |
| Random programs (`Repeat...`) | The judge below runs them, beside Yjs. |
| `StructReferences` | It checks a table of functions. `testKindsOfContent` reads and writes each kind of content. |
| `FailsObjectManipulationInDevMode` | Yjs freezes objects, and this library copies them. |
| `BestCase` | It measures how JavaScript allocates objects. |
| `CustomTypings` | It checks types of TypeScript. |
| `EmptyTypeScope` | A `YUndoManager` here always begins with a type or a document. |
| `toDOM` | There is no DOM in Pharo. |
| Large documents | They are here with fewer elements, and real texts are below. |

Yjs has two events that are left out here, `beforeAllTransactions` and
`beforeObserverCalls`, because other events tell the same.

`node judge/authors.mjs` checks what `PermanentUserData` does in Yjs itself. It
downloads the tests of Yjs that use it and the tests of snapshots, at a pinned
version, and runs them. Then it checks each case of [Who wrote and who removed a
text](authors.md) with Yjs alone. `YPermanentUserDataTest` has the same cases.

## The judge

The folder `judge` has a program for Node that runs Yjs and does what Pharo tells
it. Its packages are pinned by `package-lock.json`.

Use Node 24, or Node 22 from 22.15 on. In a rare case, `mergeUpdates` of Yjs
sorts parts whose order it does not define, and later versions of Node sort them
in another way. The same Yjs then writes other bytes. They are as valid, but a
comparison byte by byte needs one of them, and Pharo writes those of Node 24. The
judge does not start with a Node that sorts in another way.

```sh
cd judge
npm ci
node judge.mjs 45017
```

The group `Judge` has the other half. Set the environment variable
`YJS_JUDGE_PORT` to the port before you start the image, and run `YJudgeTest`.

**Random programs.** Each seed gives one program. It has several copies of a
document, some in Pharo and some in Yjs. They change all the types, with
formatting, nested types and undo. Their updates come late, twice, merged, in
another order, or in the other version of the format. In the end all the copies
must have the same content, state vector and deleted set, and write the same
bytes. Some copies are twins: one in Pharo and one in Yjs with the same client
number, which take the same steps. After each step they must have sent the same
bytes and told their observers the same.

A program with a difference says its seed. This runs it again:

```st
YJudgeProgram run: 42 on: (YJudge port: 45017)
```

In a few programs, the copies stay different in Yjs too, see
[the exceptions](convergence.md#two-exceptions). When the copies are different in
the end, the program runs again with a twin for each copy. If Pharo and Yjs then
do the same after every step, and the copies still do not become the same,
`runFrom:to:on:` does not count it. `isApartInYjs` tells it for one program, such
as the one with the seed 404568.

Two tests make a mistake on purpose, a lost update and a changed text, and check
that the judge sees it.

**Programs about authors.** `YJudgeAuthorsProgram` has three to five copies. They
take labels, some of them the same one, and say sometimes who somebody else is.
They work without a network for a while and come back. In the end a new copy reads
the bytes that one of them saved. These things must be the same in Pharo and in
Yjs:

- the bytes of the records, and that a reader writes nothing,
- the label of each client, and of each deleted element,
- the deltas between two snapshots, with the labels.

Yjs has no `YTextComparison`. So Node gets its spans, builds both texts again from
them alone, and looks up each of their elements.

Yjs does not tell who formatted a text either. So `YJudgeFormattingLog` writes it
down while the program runs: it asks for the formatting before and after each
change that a copy makes itself. When somebody gave a text its formatting, the
comparison must name them. The document
[does not say everything](authors.md#who-formatted), so the log counts two things
that the test allows in one of a hundred:

- Several people did the same offline, and the comparison names only one of them.
- Nobody chose the formatting, because the changes of several people met, and the
  comparison names one person alone. The test counts the programs with such a case.
  A label that several copies use is not counted, as it can stand for all of them.

In a few programs Yjs itself fails, because the deletion of a record arrives
[before the new record](authors.md#when-several-labels-fit). Such a program ends
there and is not counted as a difference. The test allows it in one program of
twenty.

`YJudgeFaultyUserData` makes three mistakes on purpose: it blames who wrote a text
for its deletion, records what others deleted, or looks one element too far behind
an emoji. `YJudgeFaultyComparisonReader` makes a fourth one: it takes who wrote
the last mark in front of a text for who formatted it.
`YJudgeTrustingComparisonReader` makes a fifth one: it never says that nobody may
have chosen a formatting. The tests check that the programs find each of them.

**Sessions.** Copies in Pharo, with `YClient`, and in Node, with `y-websocket`,
type at the same time through a server: first the one of `@y/websocket-server`,
then `YServer`. Their connections are cut and restored. In the end all must be
the same.

**A crowd.** `judge/crowd.mjs` is a program for Node with many clients of the
unmodified `y-websocket`, which use one server together. Each client is a person
with a document. They type, move their cursor, leave, and come back or are
followed by somebody else. Their connections break off, and their computers fall
asleep without a word. In the end it checks two things:

- All copies of a document are equal, also a new one that is read when everybody
  has left. So the server kept all that was typed.
- What the server holds is back where it began: its processes and its sockets. It
  prints the memory too, and the test looks at it.

It counts how many connections the server refused because all places were taken:
`refused` should be 0. `not connected` counts those that the system itself did not
let in, because too many came at the same moment.

It also prints how long a change takes to the others, how long a document takes to
open, and how much of the processor the server needs. `YServerCounts` tells it
what the image holds.

The same program runs against both servers. Without an address, it starts the one
of `@y/websocket-server` itself, which keeps its documents in a folder too:

```sh
cd judge
ulimit -n 8192
node crowd.mjs --clients 1000 --documents 100 --seconds 60
```

For `YServer`, start it in an image, and give its address:

```st
YServer new
	folder: 'documents' asFileReference;
	pages: YServerCounts new;
	start
```

```sh
node crowd.mjs --clients 1000 --documents 100 --seconds 60 --url ws://127.0.0.1:1234
```

Each client is an open file, for the program and for the server, so both need a
higher limit, as above. `YJudgeTest` runs a short crowd too. The results of an
hour are in [Time and memory](performance.md#a-crowd-for-an-hour).

| Variable | Meaning |
| --- | --- |
| `YJS_JUDGE_PORT` | where the judge is; without it these tests are skipped |
| `YJS_JUDGE_PROGRAMS` | how many random programs of each kind run |
| `YJS_JUDGE_SEED` | the first seed |
| `YJS_JUDGE_SECONDS` | how long a session or a crowd is |
| `YJS_JUDGE_CLIENTS` | how many clients a crowd has |

`YJudgeSession` lets several images take part in one session. Its comment shows
how.

## Real typing

The [editing traces](https://github.com/josephg/editing-traces) are recordings of
how people wrote real texts, key by key, alone or together. Pharo and Yjs write
them again. Both must end in the text of the recording, with the same bytes in
both versions of the format.

```sh
node judge/traces.mjs download
```

brings the recordings, and checks that they are the ones we know. When their
server is down for a moment, it tries again for some minutes. Set `YJS_TRACES` to
the folder `judge/traces`, and run `YTraceTest`. `YJS_TRACES_NAMES` says which
ones, with spaces between them.

`node judge/traces.mjs` runs Yjs, and writes `judge/traces.json`. The results are
in [Time and memory](performance.md).

The recordings have the licence CC BY 4.0. They are by Joseph Gentle, Martin
Kleppmann (`automerge-paper`) and Vadim Dalecky (`json-crdt-patch` and
`json-crdt-blog-post`). They are not in this repository.

## Bad bytes

`YDamage` damages good updates at random, and gives them to documents. Each one
must give a `YError`, or a document that can be read and written, in a limited
time. The tests run a few. This runs many:

```st
(YDamage seed: 1) run: 100000
```

## This documentation

The examples in the comments of the classes are run by the tests. So are the ones
in these pages, when `YJS_REPOSITORY` names the folder of the repository.

## On GitHub

Every pull request runs all of this on Linux, with fewer programs, shorter
sessions, the small recordings, and a crowd of 1 000 clients for some seconds at
each of the two servers. Pharo 13 and 14 must pass. Pharo 15 is still in
development and may break for other reasons, so it runs as an optional check.
