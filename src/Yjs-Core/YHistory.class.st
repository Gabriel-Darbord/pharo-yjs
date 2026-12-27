"
I write down what happens to a document, from now on: when each change came, from where, and what it brought. So I can tell how the document was after any of them.

```smalltalk
| document history |
document := YDocument new.
history := YHistory of: document.
(document getText: 'text') add: 'Hello'.
(document getText: 'text') add: ' world'.
history size. ""2""
((history documentAt: 1) getText: 'text') string. ""'Hello'""
```

A document does not know this itself: Yjs keeps no time, and forgets what was deleted unless `isCollecting: false` says not to. A YSnapshot needs such a document. I do not, as I keep the updates.

I keep at least the last `limit` changes. Older ones become the state that I start from. Send me stop when I am not needed any more.

"
Class {
	#name : 'YHistory',
	#superclass : 'Object',
	#instVars : [
		'document',
		'start',
		'entries',
		'limit'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YHistory class >> of: aDocument [
	"Begin to write down what happens to aDocument."

	^ self new setDocument: aDocument
]

{ #category : 'comparing' }
YHistory >> compareFrom: first to: last people: aPermanentUserData text: aBlock [
	"Compare a text after so many of my changes with the same text after more of them. aBlock gets a document and answers the text in it. As I keep the updates, the document itself may collect what is deleted. aPermanentUserData tells the labels, or is nil."

	| result before updates |
	(first between: 0 and: last) ifFalse: [ SubscriptOutOfBounds signalFor: first ].
	updates := self updatesTo: last.
	result := self newDocument isCollecting: false.
	result transact: [
			(updates first: first + 1) do: [ :each | result applyUpdate: each ].
			before := YSnapshot of: result.
			(updates allButFirst: first + 1) do: [ :each | result applyUpdate: each ] ].
	^ YTextComparison
		  of: (aBlock value: result)
		  from: before
		  to: (YSnapshot of: result)
		  people: aPermanentUserData
]

{ #category : 'accessing' }
YHistory >> document [

	^ document
]

{ #category : 'accessing' }
YHistory >> documentAfter: anEntry [

	^ self documentAt: (entries identityIndexOf: anEntry)
]

{ #category : 'accessing' }
YHistory >> documentAt: anInteger [
	"Answer a new document that is as it was after so many of my changes. 0 is before the first one."

	| result updates |
	updates := self updatesTo: anInteger.
	result := self newDocument.
	result transact: [ updates do: [ :each | result applyUpdate: each ] ].
	^ result
]

{ #category : 'accessing' }
YHistory >> entries [
	"Answer the changes, the oldest one first."

	^ document critical: [ entries asArray ]
]

{ #category : 'comparing' }
YHistory >> entriesThatAdded: aSpan [
	"Answer the changes that brought the text of a YTextSpan here, the oldest one first. Their time is when they came to this copy, and their origin is what this copy said. No other copy knows either of them."

	^ self entries select: [ :each | each added: aSpan ]
]

{ #category : 'comparing' }
YHistory >> entriesThatRemoved: aSpan [
	"Answer the changes that removed the text of a YTextSpan here. It can be another one than in the copy of who removed it."

	^ self entries select: [ :each | each removed: aSpan ]
]

{ #category : 'private' }
YHistory >> forget [
	"All that goes is merged at once, as each merge reads the whole start."

	| old |
	entries size > (limit * 5 // 4) ifFalse: [ ^ self ].
	old := entries first: entries size - limit.
	start := YUpdate merge: { start } , (old collect: [ :each | each update ]).
	entries removeFirst: old size
]

{ #category : 'initialization' }
YHistory >> initialize [

	super initialize.
	entries := OrderedCollection new.
	limit := 1000
]

{ #category : 'accessing' }
YHistory >> limit [
	"Answer how many changes I keep."

	^ limit
]

{ #category : 'accessing' }
YHistory >> limit: anInteger [

	document critical: [
			limit := anInteger.
			self forget ]
]

{ #category : 'private' }
YHistory >> newDocument [
	"Answer an empty document that knows the kinds of the roots."

	| result |
	result := YDocument new.
	document roots keysAndValuesDo: [ :name :type | result rootNamed: name type: type class ].
	^ result
]

{ #category : 'private' }
YHistory >> note: anEvent [

	entries add: (YHistoryEntry time: DateAndTime now origin: anEvent origin update: anEvent update).
	self forget
]

{ #category : 'initialization' }
YHistory >> setDocument: aDocument [

	document := aDocument.
	aDocument critical: [
			start := aDocument asUpdate.
			aDocument whenUpdatedDo: [ :event | self note: event ] for: self ]
]

{ #category : 'accessing' }
YHistory >> size [

	^ entries size
]

{ #category : 'recording' }
YHistory >> stop [
	"What I have stays readable."

	document stopTelling: self
]

{ #category : 'private' }
YHistory >> updatesTo: anInteger [
	"Answer the state from which I started, and the changes up to this one."

	^ document critical: [ { start } , ((entries first: anInteger) collect: [ :each | each update ]) ]
]
