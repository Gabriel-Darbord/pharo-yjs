# Who wrote and who removed a text

Two people edit a text without a network, and somebody else opens it later. This
page tells how that person can see who added what and who removed what, and what
nobody can know.

Yjs has a class for it, `PermanentUserData`. Its authors call it an experiment.
`YPermanentUserData` reads and writes the same data as the one of Yjs 13.6.33.

## An example

Both people say who they are with `mapTo:`. One of them comes back later as
another client. The last copy knows nothing but the saved bytes:

```smalltalk
| here there back saved late people before comparison |
here := YDocument new isCollecting: false; yourself.
(YPermanentUserData on: here) mapTo: 'user a'.
(here getText: 'text') add: 'The red house is big.'.
there := YDocument new isCollecting: false; yourself.
there applyUpdate: here asUpdate.
(YPermanentUserData on: there) mapTo: 'user b'.
before := YSnapshot of: there.

"Both work offline, and then meet."
(here getText: 'text') insert: 'old ' at: 9.
(there getText: 'text') removeFrom: 5 to: 8.
here applyUpdate: there asUpdate.

"User b starts the program again, and has a new client number."
back := YDocument new isCollecting: false; yourself.
back applyUpdate: here asUpdate.
(YPermanentUserData on: back) mapTo: 'user b'.
(back getText: 'text') add: ' Yes.'.
saved := back asUpdate.

late := YDocument new isCollecting: false; yourself.
late applyUpdate: saved.
people := YPermanentUserData on: late.
comparison := YTextComparison
	of: (late getText: 'text')
	from: before
	to: (YSnapshot of: late)
	people: people.
(people clientsOf: 'user b') size. "2"
(comparison changesOf: 'user b') size. "2"
comparison textBefore. "'The red house is big.'"
comparison textAfter. "'The old house is big. Yes.'"
comparison report
```

The report says:

```
removed at 5 by user b, written by user a: 'red '
added at 5 by user a: 'old '
added at 22 by user b: ' Yes.'
```

## Turn it on and off

Nothing of this happens by itself. A document has no labels, no observer and no
extra update until you ask for them.

- `YPermanentUserData on: aDocument` only reads. It uses the map `users`, as Yjs
  does. `on:users:` takes another map. All copies must use the same one.
- `mapTo: 'user a'` begins to write. It puts the client number of this copy under
  the label, and from then on what this copy deletes. When the document gets
  another number, that one is added too.
- `map: aNumber to: 'user a'` does the same with a number that you give.
- `mapTo:filter:` takes a block that gets the transaction and its deleted set.
  When it answers false, the deletion is not recorded.
- `stop` ends it. Nothing is written after it, not even what was waiting. What was
  read can still be asked for.

Bring the document first, and then map. [Below](#when-several-labels-fit) is why.

A deletion is recorded in a transaction of its own, right after the one that
deleted. Yjs uses a timer for it. `deferWrites` keeps the records until you send
`settle`, and `isSettled` tells whether something waits.

Only the copy that deletes records it. A copy that receives a deletion does not,
so nobody is named for what others did.

## Ask

| Question | Answer |
| --- | --- |
| `labelOfClient:`, `labelOfDeleted:` | one label or nil, the one that Yjs answers |
| `labelsOfClient:`, `labelsOfDeleted:` | all labels that fit |
| `clientsOf:`, `deletionsOf:` | what is recorded under a label |

`YText>>asDeltaIn:since:people:` is the `toDelta` of Yjs with two snapshots and
these labels. It marks only text. `YTextComparison` tells more.

## Compare two revisions

A `YTextComparison` has `spans`: the whole text in its order, with what was
removed at its place. Each `YTextSpan` tells

- what happened to it: `isAdded`, `isRemoved` or `isKept`,
- its `content`: a string, an embedded object or a shared type,
- its position and its formatting in both texts,
- `insertion`: who wrote it,
- `deletion`: who removed it,
- `formatting`: who changed which attribute. [Below](#who-formatted) is more
  about it.

Who wrote and who removed are two answers, and each is a `YAttribution`:

| `status` | Meaning |
| --- | --- |
| `#known` | exactly one label fits |
| `#unknown` | nobody recorded it |
| `#ambiguous` | several labels fit, and `labels` has all of them |

`changes` leaves out what stayed the same. `changesOf:` has the changes of one
label, from all its clients. `limits` tells in sentences what cannot be known.
`isComplete` is true when there are none.

The newer revision must have all that the older one has. Two copies that both
worked offline have snapshots of which neither contains the other. Let them meet
first, and take the newer snapshot then. Otherwise `YTextComparison` ends in a
`YError`, also when the two are in the wrong order.

A `YHistory` can compare too. It keeps the updates itself, so the document may
collect what is deleted: `compareFrom:to:people:text:`. The
[inspector](tools.md) shows it.

## Who formatted

A text does not say who formatted a word. It has marks, and each one says which
value an attribute has from there on. Who makes a word bold writes two of them.
The one behind the word sets the earlier value again, and it can be the newest
mark for text that this person never formatted. So a comparison looks for the
marks that belong together. It also looks at who removed a mark, because that
changes the formatting too.

| `status` | Meaning for formatting |
| --- | --- |
| `#known` | everybody who can have done it has the same label, and the marks show that this label chose the value |
| `#unknown` | nobody who can have done it has a label |
| `#ambiguous` | several can have done it, or did the same. One of them can be somebody unknown. |

`candidates` has a `YAttribution` for each of them. `client` is nil when there
are several, also when they share one label.

Some things are not in the document, and a comparison cannot tell them:

- **A mark that is gone.** Two people make the same word bold, and one of them
  takes it back or their mark is collected. Then only the other one may be named.
- **A part with another value.** Somebody makes a sentence red, and somebody else
  makes a word in it blue. When the blue is removed later, the word is red, and
  who made the sentence red is named.
- **A value that nobody chose.** Two people format offline, and their ranges cross
  or touch. The end of one range can then end the other one too. For example, a
  word is red. One person makes it blue, and another one makes the word before it
  red. Together, the word can have no color. The person with the blue is a
  candidate, because their change took the red away, but they did not choose this.
  So somebody unknown is a candidate too, and the status is `#ambiguous`.
- **Several values, one over the other.** The marks do not always show who chose a
  value, also when everybody is online. Then somebody unknown is a candidate, even
  when the other candidate did it.
- **Very many ranges around one place.** A comparison keeps only the marks that are
  closest to a place. When they do not decide, somebody unknown is a candidate.
- **Marks that a receiver removed.** See [below](#more-to-know).

In rare cases a comparison says `#known` for a value that nobody chose. The marks
do not tell whether somebody knew an older mark when they removed a newer one, or
that the end of their range was left out because of a mark that is gone now.

## What a label proves

Nothing. A label is a string that somebody wrote into the document. Everybody who
can change the document can write any label for any client number.

These are different things, and only the first two are in the document:

| | Where it is |
| --- | --- |
| Client number | in each element. A copy gets a new one each time it is made. It says nothing about a person. |
| Label | in the map `users`, when somebody wrote it |
| Awareness | sent beside the document. It is gone when the person is. |
| Origin of a transaction | only in the copy that made the change. Others have an origin of their own, such as their connection. |
| Time of a change | nowhere in Yjs. A `YHistory` writes down when a change came to this copy. |

`YHistory` is only in Pharo and only in one copy. It tells when and from where a
change came here. A new copy does not have it. The labels tell nothing about
time, but every copy has them. `entriesThatAdded:` and `entriesThatRemoved:` of a
history find the changes for a span.

## What a label reveals

The labels are data of the document, as the text is.

- Everybody who gets the document gets all labels and all client numbers, and can
  see how much each label wrote and removed. This includes servers and files.
- A label stays there. When you remove it from the map, its name and its data are
  collected later in the copies that collect, but older updates, files and copies
  still have them.
- The labels of people who left are still there.

Write a number that only your application understands, and no name or address.
Ask the people first.

## What collection discards

A document collects what is deleted, unless `isCollecting: false` says not to.
Then the text is gone for ever. The number of its elements, their client and the
label of who removed them stay. A comparison says so:

```smalltalk
| document text before comparison |
document := YDocument new.
text := document getText: 'text'.
text add: 'Hello world'.
before := YSnapshot of: document.
text removeFrom: 1 to: 6.
comparison := YTextComparison of: text from: before to: (YSnapshot of: document) people: nil.
comparison isComplete. "false"
comparison spans first isLost. "true"
comparison spans first length. "6"
comparison textAfter. "'world'"
```

`textBefore` is an error here. Nothing can find the text again from its number.

It is enough that one copy on the way collects. What it sends has no deleted text
any more, so a new copy that gets the document from it cannot have it either.

## When several labels fit

Yjs answers one label also when there are several. Which one it is depends on the
order in which the updates arrived. So two copies with the same bytes can give
different answers. `node judge/authors.mjs` shows each of these cases with Yjs
alone:

- **Two people delete the same text.** Both record it. Yjs names the label that a
  copy heard of first, and a comparison says `#ambiguous`.
- **One client number under two labels.** Yjs names the label that arrived last.
- **One label is new on two clients at the same time.** Each one makes a record,
  and the map keeps only one. The client numbers of the other are written again.
  The deletions in the other one lose their label. This is why the document has to
  come first.

After some orders of the updates, Yjs fails:

- A deletion waits for its timer, and in the meantime the record of its label is
  replaced. The timer ends in a `TypeError`, and the deletion gets no label.
- The deletion of a record arrives before the record that replaced it.
  `applyUpdate` ends in a `TypeError`. The text is right, but this
  `PermanentUserData` may not know what comes after.

`YPermanentUserData` does not fail in either case. It hides the label until the
new record is there, and then writes what this copy knows into it.

## More to know

- **Undo.** Text that comes back by an undo is new text, written by who undid. The
  record of the deletion stays, for the old elements.
- **What came and went** between the two revisions is in neither of them, and is
  not told.
- **Formatting** is told for text that stays. Text that is added has the
  formatting with which it came.
- **A receiver of formatted text** can remove marks that have no effect any more,
  as Yjs does. It is a change of its own, so it records the deletion of these
  marks under its own label. They are no text, so no span tells of them. But when
  the formatting of a text changed, this label can be one of the candidates.
- **Text without a label.** What was deleted before `mapTo:`, or in a program that
  does not use labels, stays unknown.
- **The same label twice in one copy.** Yjs records each deletion twice when
  `setUserMapping` is sent twice. `YPermanentUserData` records it once.
- **Yjs 14** has another design for this. It is not in this library.
