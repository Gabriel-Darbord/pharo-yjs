# Documents and shared types

A `YDocument` holds shared types, each with a name. Everybody who works on the
same document asks for the same name and the same kind:

```smalltalk
| document |
document := YDocument new.
(document getMap: 'settings') at: 'theme' put: 'dark'.
(document getArray: 'list') addAll: #( 1 2 3 ).
(document getText: 'text') add: 'Hello'.
document getXmlFragment: 'page'
```

A type is there as soon as somebody asks for it. It is empty until something is
in it. `asPlainValue` answers the content as ordinary objects of Pharo.

| Message | Class | In Yjs |
| --- | --- | --- |
| `getMap:` | `YMap` | `Y.Map` |
| `getArray:` | `YArray` | `Y.Array` |
| `getText:` | `YText` | `Y.Text` |
| `getXmlFragment:` | `YXmlFragment` | `Y.XmlFragment` |
| `getXmlElement:` | `YXmlElement` | `Y.XmlElement` |
| `getXmlText:` | `YXmlText` | `Y.XmlText` |

## Like the collections of Pharo

A map answers to the messages of a dictionary, a list to those of a sequence,
and a text to those of a string that can grow. Indexes begin at 1.

```smalltalk
| document list |
document := YDocument new.
list := document getArray: 'list'.
list add: 3; addFirst: 1; add: 2 beforeIndex: 2.
(list collect: [ :each | each * 10 ]) asArray. "#(10 20 30)"
list removeAt: 1.
list asArray. "#(2 3)"
```

`collect:`, `select:` and similar messages answer ordinary collections.

Two rules are different from other collections:

- **A type belongs to one place.** Create it with `YMap new`, put it in another
  type, and it stays there. To put it in a second place, send `copy`.
- **Plain collections are values.** An `Array` or a dictionary is copied when you
  put it in a document. It is replaced as a whole. When people should edit the
  parts of it together, use a `YArray` or a `YMap`. Do not change an `Array` or a
  dictionary that you read from a document: the others would not hear of it.

```smalltalk
| document tasks task |
document := YDocument new.
tasks := document getArray: 'tasks'.
task := YMap new.
task at: 'title' put: 'Write'.
tasks add: task.
task at: 'done' put: true.
(tasks at: 1) at: 'done'. "true"
```

## Text with formatting

```smalltalk
| document text |
document := YDocument new.
text := document getText: 'text'.
text insert: 'Hello world' at: 1.
text format: { 'bold' -> true } asDictionary from: 7 to: 11.
text insert: '!' at: 12 attributes: Dictionary new.
text string. "'Hello world!'"
```

- `insert:at:` takes the formatting of the character before it.
  `insert:at:attributes:` says which one to use.
- An attribute with the value `nil` removes that formatting.
- A dictionary or a shared type can be inserted too, such as a picture. It counts
  as one character, and `string` leaves it out.
- `asDelta` and `applyDelta:` are for whole changes, in the form that the editor
  Quill and others use.
- `changeTo:` takes the new text of a window or a field, and changes only the
  part that is different. The cursors of others stay where they are.

[Values and text](values.md) says how characters are counted.

## XML

ProseMirror, Tiptap and other editors keep their document in a `YXmlFragment`,
with a `YXmlElement` for each node and a `YXmlText` for each text.

```smalltalk
| document page paragraph |
document := YDocument new.
page := document getXmlFragment: 'page'.
paragraph := YXmlElement named: 'paragraph'.
paragraph add: (YXmlText with: 'Hello').
page add: paragraph.
page string. "'<paragraph>Hello</paragraph>'"
```

`string` is for reading. As in Yjs, it does not escape what a text holds. Do not
put it in a web page as it is.

## Transactions

Changes in one transaction are one update for the others, and one event for the
observers. They come later than the changes in Pharo:

```smalltalk
| document list count |
document := YDocument new.
list := document getArray: 'list'.
count := 0.
list whenChangedDo: [ :event | count := count + 1 ].
document transact: [ list add: 1; add: 2 ].
count. "1"
```

A transaction has an origin, which says who made the change:
`document transact: [ ... ] origin: #import`. An error in the block ends the
transaction. What was done before the error stays, because others may already
depend on it.

## Events

- `whenChangedDo:` tells of changes in one type. `whenChangedInsideDo:` also
  tells of the types inside it.
- `whenUpdatedDo:` of a document gives the bytes to send to the others.
- `document when: YDocumentLoaded do: [ ... ]` is for the other events. The
  subclasses of `YDocumentEvent` say what there is.

An event answers `delta` for lists and texts, `keys` for maps, and `path`:

```smalltalk
| document map event |
document := YDocument new.
map := document getMap: 'map'.
map at: 'a' put: 1.
map whenChangedDo: [ :each | event := each keys ].
map at: 'a' put: 2.
(event at: 'a') oldValue. "1"
```

`stopTelling:` ends it, for the object that subscribed.

## Undo and redo

A `YUndoManager` undoes what one user did, and leaves the changes of others
alone. It follows the changes whose origin it knows:

```smalltalk
| document text manager |
document := YDocument new.
text := document getText: 'text'.
manager := YUndoManager on: text.
text add: 'mine'.
document transact: [ text insert: 'theirs ' at: 1 ] origin: 'network'.
manager undo.
text string. "'theirs '"
manager redo.
text string. "'theirs mine'"
```

Changes within half a second are one step, see `captureTimeout:` and
`stopCapturing`.

An undo that brings back a text which stood in another type has a fault that comes
from Yjs, see [the exceptions](convergence.md#two-exceptions).

## Cursors

An index is wrong as soon as somebody types before it. A `YRelativePosition`
stays with its neighbour:

```smalltalk
| document text cursor |
document := YDocument new.
text := document getText: 'text'.
text add: 'world'.
cursor := YRelativePosition in: text at: 3.
text insert: 'Hello ' at: 1.
(cursor positionIn: document) index. "9"
```

`asBytes` and `asJsonValue` are what other programs with Yjs understand.

## Snapshots and history

There are two ways to see an older state.

- A `YSnapshot` is small and is part of Yjs. It names what was there. The
  document must keep what is deleted: create it with
  `YDocument new isCollecting: false; yourself`.
- A `YHistory` is only in Pharo. It writes down each change with its time, from
  the moment when you make it. It works with every document, and needs more
  memory.

```smalltalk
| document history |
document := YDocument new.
history := YHistory of: document.
(document getText: 'text') add: 'one'.
(document getText: 'text') add: ' two'.
((history documentAt: 1) getText: 'text') string. "'one'"
```

`YTextComparison` tells what happened to a text between two snapshots. With
labels in the document it also tells who did it, see
[Who wrote and who removed a text](authors.md).

## Several processes

A document has a lock. A transaction and an update take it, so two processes
can change a document at the same time.

Reading does not take the lock. When another process may change the document
while you read, such as the one of a `YClient`, read it like this:

```smalltalk
| document |
document := YDocument new.
document critical: [ (document getText: 'text') string ]
```

A window should have a copy of its own, see [the notepad](tools.md#the-notepad).
