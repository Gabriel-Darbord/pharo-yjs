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
| a small change reaches ten other clients | 0.33 ms | 0.49 ms |
| 200 open connections, both ends, nothing said yet | 6.7 MB | 9.1 MB |
| the same, after 2 000 letters from each side | 9.8 MB | 13.1 MB |
| open a text of 4 MB in one piece | 340 ms | 839 ms |
| open a list of 4 MB in many pieces | 420 ms | 1 066 ms |
| open 4 MB that cannot be compressed | 330 ms | 923 ms |
| load the group `Network`, with nothing in the cache | 3.4 s | 1.7 s |

Measured with Pharo 14 on an Apple M5 Max. pharo-websocket also needs 5 MB once,
for the engines that compress. All connections share them, so they are not in the
table.

We measured our own again after the server learned to serve a thousand clients.
The numbers of pharo-websocket are from before, when our own needed 0.34 ms for the
small change. The older version, measured again in the same way on the same day,
needs 0.33 ms too. In 45 rounds of each, taken in turn, the new one was 3 % slower:
0.338 ms, and 0.328 ms before. With eleven clients of `y-websocket` outside of the
image, it was 3 % faster: 0.174 ms, and 0.179 ms before.

We keep our own, for these reasons:

- Small changes are what the server sends most, and they take more than a third
  longer. Both set the same number of timers. But pharo-websocket starts a process
  for nearly every message that it sends. Our own sends in the process that has
  something to say, and starts one only when the network is full.
- A connection needs more memory. Without compression the 200 connections need
  11.4 MB after the 2 000 letters, which is still more.
- A large document opens more slowly. When the network is full, both wait before
  they try again. pharo-websocket waits 5 ms each time. `YSocket` begins with 1 ms
  and waits longer while nothing goes out, up to 20 ms. So a fast reader gets the
  document at once, and one that sleeps costs little.
- Little code goes away. Counted in lines of methods, it is about 200 here, and
  1 000 in the package of Zinc. pharo-websocket brings 3 800.

Loading is faster with pharo-websocket, because Metacello brings the whole
repository of Zinc for that one package. This happens once for each image, and
does not outweigh the rest.

To measure our own again, load the group `Judge`:

```st
YNetworkMeasure new measure
```

## A crowd for an hour

[The crowd](checks.md#the-judge) is 1 000 clients of the unmodified `y-websocket`
on 100 documents, for one hour. Each person types every two seconds. In this hour
they left about 11 600 times, lost their connection 11 600 times, and fell asleep
6 650 times. Both servers kept their documents in a folder.

In the end all copies of each document were equal, also a new one that was read
when everybody had left. `YServer` refused nobody, and had no error to tell.

| | `YServer` | `@y/websocket-server` 0.1.1 |
| --- | ---: | ---: |
| all 1 000 are connected | 2.0 s | 0.5 s |
| a change reaches another client, median | 0.7 ms | 0.7 ms |
| the same, 99 of 100 are faster than | 174 ms | 171 ms |
| the same, the slowest | 1.0 s | 1.2 s |
| a document is open, median | 3.1 ms | 2.6 ms |
| the same, 99 of 100 are faster than | 472 ms | 539 ms |
| all copies are equal, after the last letter | 2.6 s | 2.7 s |
| of one processor | 29 % | 24 % |

What each server held:

| | `YServer` | `@y/websocket-server` 0.1.1 |
| --- | ---: | ---: |
| memory before | 70.0 MB | 15.6 MB |
| memory with the crowd | 523.9 MB | 574.0 MB |
| memory after all have left | 70.1 MB | 15.5 MB |
| the most that the system gave it | 865 MB | 1 006 MB |
| sockets before, with the crowd, after | 4, 1 027, 4 | 1, 1 040, 1 |
| processes, or timers in Node | 17, 1 040, 17 | 0, 1 139, 0 |

Measured with Pharo 14 and Node 24.24.0 on an Apple M5 Max, both servers at the
same time. The image of Pharo itself needs the 70 MB.

- **The long times** are not those of the servers alone. All 1 000 clients of a
  server are in one program, which stops for more than a second itself. In a
  crowd of some seconds, while the documents are small, 99 of 100 changes need
  less than 10 ms.
- **The image collects its garbage** in about a quarter of a second when it holds
  this much, and everybody waits meanwhile. In this hour it needed 30 seconds in
  all for that.
- **When all come at the same moment,** the system lets only some of them wait at
  the door. It turns the others away before the server sees them, and `y-websocket`
  tries again by itself.
- **On Linux** the server needs more of the processor: between 90 and 100 % of one
  with 1 000 clients, on the computers of GitHub, where the server in Node needs
  between 25 and 45 %. The virtual machine tells the system about every open socket
  again each time it waits. Half of the changes still arrive in about 3 ms.

[Checks](checks.md#the-judge) says how to send the crowd again.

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
