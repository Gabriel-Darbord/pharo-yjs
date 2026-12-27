# Time and memory

These are the recordings of [real typing](checks.md#real-typing), written again
in Pharo and in Yjs, key by key. The bytes that both write are the same.

- *Edit* is the time to type the whole text, with one transaction for each step.
- *Read* is the time to read the finished document from its update.
- *Memory* is what the finished document needs.

Two recordings are of people who type at the same time. There, each writer has a
copy, and *edit* contains the exchange of the updates.

| Recording | Steps | Characters | Bytes | Edit, Pharo | Edit, Yjs | Read, Pharo | Read, Yjs | Memory, Pharo | Memory, Yjs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `automerge-paper` | 259 778 | 104 852 | 223 414 | 3 032 ms | 645 ms | 20 ms | 9 ms | 2.4 MB | 3.8 MB |
| `seph-blog1` | 137 154 | 56 769 | 217 673 | 1 691 ms | 255 ms | 26 ms | 12 ms | 3.0 MB | 4.8 MB |
| `rustcode` | 36 981 | 65 218 | 168 507 | 461 ms | 87 ms | 15 ms | 8 ms | 2.7 MB | 3.0 MB |
| `sveltecomponent` | 18 335 | 18 451 | 62 103 | 231 ms | 47 ms | 6 ms | 4 ms | 0.9 MB | 1.7 MB |
| `json-crdt-patch` | 18 639 | 49 302 | 89 205 | 189 ms | 47 ms | 5 ms | 5 ms | 0.9 MB | 1.7 MB |
| `json-crdt-blog-post` | 21 411 | 31 510 | 54 685 | 245 ms | 52 ms | 3 ms | 3 ms | 0.5 MB | 1.3 MB |
| `friendsforever_flat` | 26 078 | 21 362 | 53 220 | 287 ms | 52 ms | 4 ms | 4 ms | 0.9 MB | 1.7 MB |
| `clownschool_flat` | 23 136 | 21 148 | 59 134 | 255 ms | 52 ms | 5 ms | 4 ms | 1.0 MB | 1.9 MB |
| `friendsforever` (together) | 26 078 | 21 362 | 38 745 | 598 ms | 143 ms | 2 ms | 3 ms | 0.8 MB | – |
| `clownschool` (together) | 23 136 | 21 148 | 32 913 | 833 ms | 168 ms | 1 ms | 2 ms | 0.3 MB | – |

Measured with Pharo 14 and Node 26.0.0 on an Apple M5 Max. Only compare the
numbers of one line with each other: another computer gives other ones.

Typing a whole text takes between four and seven times as long as in Yjs. That
is still far below what a person notices: one step takes about a hundredth of a
millisecond. A document in Pharo needs less memory than one in Yjs.

To measure again:

```sh
node judge/traces.mjs
```

```st
(YTrace fromFile: 'judge/traces/rustcode.json.gz' asFileReference) measure
```

## Who wrote and who removed what

An invented text by 100 people with 100 000 edits. Each person comes ten times, as
a new client under the same [label](authors.md). In the end 44 444 pieces are
removed, and the document has 2.6 MB.

| | Time |
| --- | ---: |
| read the document | 430 ms |
| read the labels | 61 ms |
| compare two revisions, with labels | 655 ms |
| compare two revisions, without labels | 295 ms |

There are two ways to find who removed an element:

| | One set for each label | One index of all deletions |
| --- | ---: | ---: |
| build it | with the labels | 23 ms more |
| memory | 2.3 MB | 2.3 MB more |
| one question | 25 µs | 0.1 µs |

`YPermanentUserData` has one set for each label, as Yjs does, and finds a place in
it by halving. An index answers much faster. But a comparison asks once for each
removed piece, so an index saves less than half a second here. It doubles the
memory, and has to follow each new deletion. So the simple way stays. A
comparison goes through the text once, and never through the whole document for
one question.

For a formatting, a comparison also looks at marks in front of the place. It keeps
only a limited number of them, and the ranges that are open there. So the time
grows with the length of the text, also when a color holds everywhere. It grows
faster only when very many ranges lie inside of each other.

To measure again, load the group `Judge`. It takes some minutes to write the text:

```st
(YAuthorsMeasure users: 100 edits: 100000) measure
```

## The network

The client and the server have WebSockets of their own, on top of those of Zinc.
[pharo-websocket](https://github.com/Gabriel-Darbord/pharo-websocket) does the
same work, and can also compress. We tried it in the place of our own, at the
commit `a2fbc68`, with the messages of `YClient` and `YServer` unchanged.
Everything runs in one image, and each number is the median of several runs:

| | Our own | pharo-websocket |
| --- | ---: | ---: |
| a small change reaches ten other clients | 0.34 ms | 0.49 ms |
| 200 open connections, both ends, nothing said yet | 8.0 MB | 9.1 MB |
| the same, after 2 000 letters from each side | 10.9 MB | 13.1 MB |
| open a text of 4 MB in one piece | 1 569 ms | 839 ms |
| open a list of 4 MB in many pieces | 2 500 ms | 1 066 ms |
| open 4 MB that cannot be compressed | 2 203 ms | 923 ms |
| load the group `Network`, with nothing in the cache | 3.2 s | 1.7 s |

Measured with Pharo 14 on an Apple M5 Max. pharo-websocket also needs 5 MB once,
for the engines that compress. All connections share them, so they are not in the
table.

We keep our own, for these reasons:

- Small changes are what the server sends most, and they take more than a third
  longer. Both set the same number of timers. But pharo-websocket starts a process
  for nearly every message that it sends, and our own keeps one for each
  connection.
- A connection needs more memory. Without compression the 200 connections need
  11.4 MB after the 2 000 letters, which is still more.
- A large document opens faster for one reason only. When the network is full,
  `YSocket` waits 20 ms before it tries again, and pharo-websocket waits 5 ms.
  With 2 ms in `YSocket`, the three documents open in 440, 570 and 394 ms. So
  the other library is not needed for that.
- Little code goes away. Counted in lines of methods, it is about 200 here, and
  1 000 in the package of Zinc. pharo-websocket brings 3 800.

Loading is faster with pharo-websocket, because Metacello brings the whole
repository of Zinc for that one package. This happens once for each image, and
does not outweigh the rest.

To measure our own again, load the group `Judge`. The first line makes room for
200 connections in the virtual machine:

```st
Smalltalk vm maxExternalSemaphoresSilently: 8192.
YNetworkMeasure new measure
```

## What costs time

- **Many small transactions.** Each one tells its observers and makes an update.
  Put changes that belong together in one `transact:`.
- **Thousands of letters typed one by one in one transaction.** Each one looks
  through all those before it, as in Yjs, because they become one piece only at the
  end. Add them as one string.
- **Indexes far apart in a long text.** The document remembers some places near
  the last changes. A jump to another place has to look for it.
- **`string`, `asArray` and `do:`** go through the whole type. Use the events to
  learn what changed.
- **Deleted elements** stay in the document as short notes, and are passed on the
  way to an index. Many small deletions at different places, by several people,
  make a document slower than its length tells.
