"
I am an example: a window for a text that others edit at the same time, in other windows, images or web pages.

```
YNotepad example
```

starts a server on this computer, opens me on its document, and opens a page with the same text in the browser. The page loads Yjs from the Internet.

I show how a window works with a document that changes from outside. The document belongs to the network, whose processes change it at any time. So I have a copy of it for myself, which only changes in the process of the windows. The copies send each other their updates, as two computers do. So what I show is always what my copy holds, and nobody waits for anybody.

"
Class {
	#name : 'YNotepad',
	#superclass : 'SpPresenter',
	#instVars : [
		'shared',
		'copy',
		'text',
		'people',
		'awareness',
		'later',
		'closing'
	],
	#category : 'Yjs-Examples-Notepad',
	#package : 'Yjs-Examples',
	#tag : 'Notepad'
}

{ #category : 'accessing' }
YNotepad class >> documentName [

	^ 'notepad'
]

{ #category : 'examples' }
YNotepad class >> example [
	"Edit one text in a window and in a web page."

	<sampleInstance>
	| server window |
	server := self serveOn: 0.
	window := self on: (server documentNamed: self documentName) awareness: (server awarenessNamed: self documentName).
	window whenClosedDo: [ server stop ].
	WebBrowser openOn: server pageUrl.
	^ window open
]

{ #category : 'opening' }
YNotepad class >> on: aDocument awareness: anAwareness [
	"Answer a window that is not open yet. aDocument may be the one of a server or of a client."

	^ (self on: aDocument)
		  awareness: anAwareness;
		  yourself
]

{ #category : 'opening' }
YNotepad class >> openOnServerAt: aString name: aName [
	"Edit a text of a server elsewhere, such as 'ws://127.0.0.1:8080'."

	| client window |
	client := YClient document: YDocument new url: aString name: aName.
	client connect.
	window := self on: client document awareness: client awareness.
	window whenClosedDo: [ client release ].
	^ window open
]

{ #category : 'opening' }
YNotepad class >> serveOn: anInteger [
	"Answer a server that has the page. The text is in the memory only."

	^ (YServer on: anInteger)
		  pages: (ZnValueDelegate with: [ :request | YNotepadPage new responseFor: request ]);
		  start
]

{ #category : 'accessing' }
YNotepad >> awareness: anAwareness [
	"Say that somebody works here, and show who else does."

	awareness := anAwareness.
	awareness whenChangedDo: [ :event | self later: [ self showPeople ] ] for: self.
	awareness localState: { ('user' -> { ('name' -> 'Pharo') } asDictionary) } asDictionary.
	self showPeople
]

{ #category : 'initialization' }
YNotepad >> connectPresenters [

	shared critical: [
			copy applyUpdate: shared asUpdate.
			shared whenUpdatedDo: [ :event | (event isNewFor: self) ifTrue: [ self later: [ self receive: event update ] ] ] for: self ].
	copy whenUpdatedDo: [ :event | (event isNewFor: self) ifTrue: [ shared applyUpdate: event update origin: self ] ] for: self.
	self show.
	text whenTextChangedDo: [ :string | self type: string ]
]

{ #category : 'editing' }
YNotepad >> copyText [

	^ copy getText: 'text'
]

{ #category : 'layout' }
YNotepad >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: text;
		  add: people expand: false;
		  yourself
]

{ #category : 'initialization' }
YNotepad >> initialize [

	later := [ :block | self defer: block ].
	closing := [ ].
	super initialize
]

{ #category : 'initialization' }
YNotepad >> initializePresenters [

	text := self newText.
	people := self newLabel
]

{ #category : 'initialization' }
YNotepad >> initializeWindow: aWindowPresenter [

	aWindowPresenter
		title: 'Notepad';
		initialExtent: 500 @ 300;
		whenClosedDo: [ self leave ]
]

{ #category : 'accessing' }
YNotepad >> later: aBlock [
	"Evaluate aBlock in the process of the windows."

	later value: aBlock
]

{ #category : 'accessing' }
YNotepad >> laterBlock: aBlock [
	"aBlock takes the blocks that change what I show, which only one process may do. Without a window a test does it."

	later := aBlock
]

{ #category : 'editing' }
YNotepad >> leave [

	shared stopTelling: self.
	copy destroy.
	awareness ifNotNil: [
			awareness
				stopTelling: self;
				leave ].
	closing value
]

{ #category : 'editing' }
YNotepad >> nameOf: aState [
	"Everybody can write what they want there."

	| user |
	user := (aState isDictionary
		         ifTrue: [ aState ]
		         ifFalse: [ Dictionary new ]) at: 'user' ifAbsent: [ nil ].
	^ (user isDictionary
		   ifTrue: [ user at: 'name' ifAbsent: [ '?' ] ]
		   ifFalse: [ '?' ]) displayString truncateTo: 40
]

{ #category : 'accessing' }
YNotepad >> people [

	^ people
]

{ #category : 'editing' }
YNotepad >> receive: anUpdate [
	"The cursor holds on to the character behind it."

	| cursor |
	cursor := text cursorPositionIndex ifNotNil: [ :index |
		          YRelativePosition in: self copyText at: (index min: self copyText size + 1) ].
	copy applyUpdate: anUpdate origin: self.
	self show.
	cursor ifNotNil: [ text cursorPositionIndex: (cursor positionIn: copy) index ]
]

{ #category : 'initialization' }
YNotepad >> setModelBeforeInitialization: aDocument [

	shared := aDocument.
	copy := YDocument new
]

{ #category : 'editing' }
YNotepad >> show [

	text text: self copyText string withInternalLineEndings
]

{ #category : 'editing' }
YNotepad >> showPeople [

	people label: 'Here: ' , (', ' join: (awareness states values collect: [ :each | self nameOf: each ]))
]

{ #category : 'accessing' }
YNotepad >> text [

	^ text
]

{ #category : 'editing' }
YNotepad >> type: aString [
	"What I just showed comes here too, and changes nothing."

	self copyText changeTo: aString withUnixLineEndings
]

{ #category : 'accessing' }
YNotepad >> whenClosedDo: aBlock [

	closing := aBlock
]
