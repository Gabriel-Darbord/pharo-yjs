"
I am a mark in the history of a document: what was in it at one moment. I am small, as I hold names and no content. The document must keep what is deleted, or it cannot show an older state any more.

```smalltalk
| document text before |
document := YDocument new isCollecting: false; yourself.
text := document getText: 'text'.
text insert: 'Hello world' at: 1.
before := YSnapshot of: document.
text removeFrom: 1 to: 6.
text string. ""'world'""
(before documentFrom: document) in: [ :old | (old getText: 'text') string ]. ""'Hello world'""
text asDeltaIn: before
```

Reference: `Snapshot.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YSnapshot',
	#superclass : 'Object',
	#instVars : [
		'deletions',
		'stateVector'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YSnapshot class >> deletions: aDeleteSet stateVector: aStateVector [

	^ self new setDeletions: aDeleteSet stateVector: aStateVector
]

{ #category : 'instance creation' }
YSnapshot class >> empty [
	"Answer the state in which nothing was there yet."

	^ self deletions: YDeleteSet new stateVector: YStateVector new
]

{ #category : 'instance creation' }
YSnapshot class >> fromBytes: aByteArray [

	^ self readFrom: (YUpdateDecoderV1 on: aByteArray)
]

{ #category : 'instance creation' }
YSnapshot class >> fromBytesV2: aByteArray [

	^ self readFrom: (YUpdateDecoderV2 onRest: aByteArray)
]

{ #category : 'instance creation' }
YSnapshot class >> of: aDocument [
	"Answer the present state of aDocument."

	^ aDocument critical: [ self deletions: aDocument store deleteSet stateVector: aDocument stateVector ]
]

{ #category : 'instance creation' }
YSnapshot class >> readFrom: aDecoder [

	| snapshot |
	snapshot := self deletions: (YDeleteSet readFrom: aDecoder) compact stateVector: (YStateVector readFrom: aDecoder).
	aDecoder atEnd ifFalse: [ YDecodeError signal: 'There are bytes after the snapshot' ].
	^ snapshot
]

{ #category : 'comparing' }
YSnapshot >> = anObject [

	^ self class = anObject class and: [ deletions = anObject deletions and: [ stateVector = anObject stateVector ] ]
]

{ #category : 'converting' }
YSnapshot >> asBytes [

	^ YUpdateEncoderV1 streamContents: [ :encoder | self writeOn: encoder ]
]

{ #category : 'converting' }
YSnapshot >> asBytesV2 [

	^ YUpdateEncoderV2 restOf: [ :encoder | self writeOn: encoder ]
]

{ #category : 'testing' }
YSnapshot >> containsAllOf: anUpdate [

	anUpdate endClocks clientsAndClocksDo: [ :client :clock | (stateVector clockOf: client) < clock ifTrue: [ ^ false ] ].
	^ (YDeleteSet merge: {
			   deletions.
			   anUpdate deletions }) = deletions
]

{ #category : 'testing' }
YSnapshot >> containsUpdate: aByteArray [
	"Answer whether an update in version 1 of the format brings nothing new."

	^ self containsAllOf: (YUpdate fromBytes: aByteArray)
]

{ #category : 'testing' }
YSnapshot >> containsUpdateV2: aByteArray [

	^ self containsAllOf: (YUpdate fromBytesV2: aByteArray)
]

{ #category : 'private' }
YSnapshot >> cutItemsIn: aTransaction [
	"Cut the items that belong to me only in part, so that includes: is right for all of each item."

	| done |
	done := aTransaction meta at: self class ifAbsentPut: [ IdentitySet new ].
	(done includes: self) ifTrue: [ ^ self ].
	done add: self.
	stateVector clientsAndClocksDo: [ :client :clock |
			clock < (aTransaction store clockOf: client) ifTrue: [
				aTransaction store structStartingAt: (YId client: client clock: clock) in: aTransaction ] ].
	aTransaction structsIn: deletions do: [ :each |  ]
]

{ #category : 'accessing' }
YSnapshot >> deletions [

	^ deletions
]

{ #category : 'restoring' }
YSnapshot >> documentFrom: aDocument [
	"Answer a new document with what was in aDocument at that moment. aDocument must have kept what was deleted since."

	| update |
	aDocument isCollecting ifTrue: [ YError signal: 'The document throws away what is deleted: see YDocument>>isCollecting:' ].
	update := aDocument transact: [ :transaction | self updateIn: transaction ].
	^ YDocument new
		  applyUpdateV2: update origin: 'snapshot';
		  yourself
]

{ #category : 'comparing' }
YSnapshot >> hash [

	^ deletions hash bitXor: stateVector hash
]

{ #category : 'testing' }
YSnapshot >> includes: anItem [
	"Answer whether anItem was there and not deleted."

	^ (self knows: anItem) and: [ (deletions includesStruct: anItem) not ]
]

{ #category : 'testing' }
YSnapshot >> includesAllOf: aSnapshot [
	"Answer whether I can be a later state than aSnapshot: I know all its elements, and all that was deleted there is deleted here."

	aSnapshot stateVector clientsAndClocksDo: [ :client :clock | (stateVector clockOf: client) < clock ifTrue: [ ^ false ] ].
	^ (YDeleteSet merge: {
			   deletions.
			   aSnapshot deletions }) = deletions
]

{ #category : 'testing' }
YSnapshot >> knows: anItem [
	"Answer whether anItem was there already, deleted or not."

	^ (stateVector clockOf: anItem client) > anItem clock
]

{ #category : 'initialization' }
YSnapshot >> setDeletions: aDeleteSet stateVector: aStateVector [

	deletions := aDeleteSet.
	stateVector := aStateVector
]

{ #category : 'accessing' }
YSnapshot >> stateVector [

	^ stateVector
]

{ #category : 'restoring' }
YSnapshot >> updateIn: aTransaction [

	| clients store |
	store := aTransaction store.
	self cutItemsIn: aTransaction.
	clients := stateVector clients select: [ :each | (stateVector clockOf: each) > 0 ].
	^ YUpdateEncoderV2 streamContents: [ :encoder |
			  encoder writeUint: clients size.
			  clients do: [ :client | (store listOf: client) writeOn: encoder client: client upTo: (stateVector clockOf: client) ].
			  deletions writeOn: encoder ]
]

{ #category : 'private' }
YSnapshot >> writeOn: anEncoder [

	deletions writeOn: anEncoder.
	stateVector writeOn: anEncoder
]
