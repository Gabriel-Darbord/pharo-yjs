# Inspector and notepad

## Inspector

The group `Tools` is part of the usual load. It adds panes to the inspector:

| Inspect | Pane | What it shows |
| --- | --- | --- |
| a `YDocument` | Shared types | a tree of everything in the document |
| | Changes by client | who wrote how much, and what was deleted |
| a `YMap`, `YArray` or other type | Items | a tree of what is in it |
| a `YText` | Text, Formatting | the text, and its parts with their attributes |
| a `YXmlFragment` | XML | the nodes as text |
| a `YHistory` | Changes | each change, and the document after it |
| | Compare | what happened to a text between two changes, and who did it |
| a `YTextComparison` | Who changed it | each change, with how its author is known |

Yjs does not know when a change was made. To see the history of a document, make
a `YHistory` before the changes come, and inspect it:

```st
history := YHistory of: document.
"... people edit ..."
history inspect
```

`Compare` reads the labels of [`YPermanentUserData`](authors.md) when the document
has some. Without them it shows the client numbers. This makes a history of two
people who work offline, and of one who comes back:

```st
YHistory exampleOfTwoAuthors inspect
```

## The notepad

The group `Examples` has a text that you edit in Pharo and in a browser at the
same time:

```st
YNotepad example
```

This starts a server on this computer, opens a window on its document, and opens
a web page with the same text. Type in both. Below the text you see who is here.
Close the window to stop the server.

The page has a text area and the unmodified Yjs. It loads Yjs from `esm.sh`, so
the browser needs the Internet.

`YNotepad openOnServerAt: 'ws://localhost:1234' name: 'notes'` opens the window
on another server.

## A window on a document that others change

`YNotepad` shows how to do it. The changes of others come in the process of the
network, and a window may only change in the process of the user interface. So:

1. The network has a document, and the window has a copy of it.
2. The two send each other their updates, as two computers do. Updates for the
   window are applied in the process of the user interface.
3. When the user types, `changeTo:` takes the text of the window.
4. When a change comes from outside, a `YRelativePosition` keeps the cursor at
   its place.

So the window never waits for the network, and what it shows is always what its
copy holds.
