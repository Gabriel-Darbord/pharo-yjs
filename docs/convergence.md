# What "become the same" means

## What is promised

When two copies have received the same updates, they hold the same: the same
content, the same formatting, the same deleted elements.

- The **order** of the updates makes no difference. An update that comes before
  one that it needs waits until that one is there. `isWaiting` tells it.
- An update that comes **twice** makes no difference.
- Updates can be **merged** on the way.
- No server and no clock decides. Two copies need nothing but the updates.
- Nobody has to be online. A copy that was away for a month gets what it does not
  have, and gives what the others do not have.

This holds between Pharo and Yjs too, and for the same steps both write the same
bytes. [How it is checked](checks.md) tells how that is tested.

There is **one exception**, and Yjs has it too. JavaScript counts an emoji as two
units. A delta in units that *keeps* only the first of them, such as
`[{"retain": 1}]` before `🚀abc`, cuts the emoji in this copy: the text is `��abc`
from then on. No event and no update tells of it, so the others still have
`🚀abc`. Both have the same state vector, so neither finds that something is
missing, and an exchange of updates does not make them the same again.
A delta that inserts or deletes in the middle of an emoji is no problem, because
its update cuts the emoji in every copy.

Only `applyUnitDelta:` can do this. All other messages count characters. Give it
only deltas that begin and end each step between two characters, as editors
make them.

## What is not promised

**That the result is what people wanted.** The copies agree, but nobody asked
the authors. Read these cases before you decide how to store your data:

- *Two people store something at the same key of a map.* One value wins, the same
  in every copy. The other one is gone. It is not always the later one: a
  document does not know the time.
- *Two people type at the same place.* Both texts stay, one after the other. It
  is not decided by time which one is first.
- *Two people correct the same word.* Both corrections may stay: `colour` and
  `colour` typed at once is `colourcolour`.
- *Two people move the same element of a list.* There is no message to move.
  Who removes it and adds it again at the same time as somebody else has it
  twice.
- *Somebody deletes a paragraph, and somebody else types in it.* What is deleted
  stays deleted, with what was typed in it.
- *A number in a map that two people count up at the same time.* One of the two
  counts is lost. Give each writer a key of its own, and add the values up.
- *Your rules.* "There is at most one title" can be true in each copy and false
  after they met. Check your rules when you read the document, not only when you
  write it.

**That everybody has the same now.** The copies are the same when the updates
have arrived, and not before. `isSynced` of a client tells that it got what the
server had. It does not tell that the server got everything from you.

**That old content is gone.** A deleted text leaves the document as soon as
nobody needs it for undo, but the updates that brought it may still be in files,
at other people and in a `YHistory`. The number and the length of what was
deleted stay in the document for ever.

**Protection from people who may write.** Every writer can delete everything, or
write in the name of another client number. Decide at the server who may have a
document. There is no right to change only a part of it.

## What you must do

- **One client number for each copy.** `clientId` is random and new for every
  `YDocument`. Never write with the same number in two copies: they would give
  the same name to different things, and this cannot be repaired. When an image
  is saved and started again, a document takes a new number by itself, because
  the same image may have been started twice.
- **Agree on names and kinds.** All programs must ask for `getText: 'text'` when
  the others do.
- **Do not fill a new document on each copy.** When every copy adds the first
  title at its start, the title is there several times. Let one of them do it.
