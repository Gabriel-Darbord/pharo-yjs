"
I tell how many bytes a document can grow at most when it takes over an update. The document does not change by it.

The size of the update alone does not tell it. A deletion is a few bytes long, but it can cut an item in two, and each half says anew where it stands. A deleted type takes with it whatever is in it, and all of that must be told as deleted.

```smalltalk
| document update |
document := YDocument new.
(document getText: 'text') add: 'Hello'.
update := YUpdate fromBytes: #[ 0 0 ].
YUpdateGrowth of: update in: document. ""0""
```

I count too much rather than too little: `parts` are the places where the document can be cut, and `elements` the items that go with a type that is deleted.
"
Class {
	#name : 'YUpdateGrowth',
	#superclass : 'Object',
	#instVars : [
		'document',
		'parts',
		'elements',
		'visited'
	],
	#category : 'Yjs-Core-Document',
	#package : 'Yjs-Core',
	#tag : 'Document'
}

{ #category : 'constants' }
YUpdateGrowth class >> bytesOfElement [
	"How many bytes tell at most that one element is deleted: its client, its clock and its length, each as a number of up to eight bytes."

	^ 32
]

{ #category : 'constants' }
YUpdateGrowth class >> bytesOfPart [
	"How many bytes come at most from one struct or one range of deletions. It cuts two items, and each cut writes the two neighbours of the new item. One element is told as deleted."

	^ 128
]

{ #category : 'evaluating' }
YUpdateGrowth class >> of: anUpdate in: aDocument [
	"Answer the number of bytes that come on top of those of the update. What waits in the document may be used with it, so it counts too."

	| growth |
	growth := self new setDocument: aDocument.
	growth noteUpdate: anUpdate.
	aDocument store pendingParts do: [ :each | growth noteUpdate: each ].
	^ growth bytes
]

{ #category : 'accessing' }
YUpdateGrowth >> bytes [

	^ parts * self class bytesOfPart + (elements * self class bytesOfElement)
]

{ #category : 'initialization' }
YUpdateGrowth >> initialize [

	super initialize.
	parts := elements := 0.
	visited := IdentitySet new
]

{ #category : 'private' }
YUpdateGrowth >> itemReplacedBy: aStruct [
	"What is stored at a key deletes the value that is there now. Answer the item of that value, or nil."

	| neighbour key type |
	aStruct isItem ifFalse: [ ^ nil ].
	neighbour := aStruct origin ifNil: [ aStruct rightOrigin ].
	neighbour
		ifNil: [
				key := aStruct parentSub.
				key ifNotNil: [ type := aStruct parent knownTypeIn: document ] ]
		ifNotNil: [
				| item |
				item := document store itemAt: neighbour.
				item ifNil: [ ^ nil ].
				key := item parentSub.
				type := item parent ].
	^ (key isNil or: [ type isNil ]) ifFalse: [ type itemAt: key ]
]

{ #category : 'noting' }
YUpdateGrowth >> noteDeletionOf: aStruct [
	"Count what is in the type that aStruct holds, once."

	| type |
	(aStruct isItem and: [ aStruct isDeleted not ]) ifFalse: [ ^ self ].
	type := aStruct type ifNil: [ ^ self ].
	(visited includes: type) ifTrue: [ ^ self ].
	visited add: type.
	type itemsDo: [ :each | self noteElement: each ].
	type entries valuesDo: [ :each | self noteElement: each ]
]

{ #category : 'noting' }
YUpdateGrowth >> noteElement: anItem [

	anItem isDeleted ifTrue: [ ^ self ].
	elements := elements + 1.
	self noteDeletionOf: anItem
]

{ #category : 'noting' }
YUpdateGrowth >> noteRanges: aCollection of: aClient [

	| list |
	list := document store listOf: aClient.
	list ifNil: [ ^ self ].
	aCollection do: [ :each | list structsFrom: each clock to: each endClock do: [ :struct | self noteDeletionOf: struct ] ]
]

{ #category : 'noting' }
YUpdateGrowth >> noteUpdate: anUpdate [

	anUpdate structs do: [ :each |
			parts := parts + 1.
			(self itemReplacedBy: each) ifNotNil: [ :item | self noteDeletionOf: item ] ].
	(YDeleteSet merge: { anUpdate deletions }) clientsAndRangesDo: [ :client :ranges |
			parts := parts + ranges size.
			self noteRanges: ranges of: client ]
]

{ #category : 'initialization' }
YUpdateGrowth >> setDocument: aDocument [

	document := aDocument
]
