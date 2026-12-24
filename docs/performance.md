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
