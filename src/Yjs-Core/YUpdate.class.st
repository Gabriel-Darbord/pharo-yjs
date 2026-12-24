"
I am an update that was read from bytes: a list of structs and a YDeleteSet. Reading checks the whole of the bytes, so that a document is not changed by the first half of a wrong update.

My class side works on updates without a document. The plain messages take version 1 of the format, those with V2 in their name version 2:

```smalltalk
| document first both |
document := YDocument new.
(document getArray: 'a') add: 1.
first := document asUpdate.
(document getArray: 'a') add: 2.
both := YUpdate merge: { first. document asUpdate }.
(YUpdate stateVectorOf: both) = document stateVectorBytes. ""true""
```

Reference: `updates.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUpdate',
	#superclass : 'Object',
	#instVars : [
		'structs',
		'deletions'
	],
	#classVars : [
		'MaximumStructs'
	],
	#category : 'Yjs-Core-Document',
	#package : 'Yjs-Core',
	#tag : 'Document'
}

{ #category : 'converting' }
YUpdate class >> difference: aByteArray since: vectorBytes [
	"Answer the part of an update that somebody with the state vector in vectorBytes does not have. All the deletions stay in."

	^ ((self fromBytes: aByteArray) since: (YStateVector fromBytes: vectorBytes)) asBytes
]

{ #category : 'converting' }
YUpdate class >> differenceV2: aByteArray since: vectorBytes [

	^ ((self fromBytesV2: aByteArray) since: (YStateVector fromBytes: vectorBytes)) asBytesV2
]

{ #category : 'instance creation' }
YUpdate class >> fromBytes: aByteArray [
	"Read an update in version 1 of the format."

	^ self readFrom: (YUpdateDecoderV1 on: aByteArray)
]

{ #category : 'instance creation' }
YUpdate class >> fromBytesV2: aByteArray [
	"Read an update in version 2 of the format."

	^ self readFrom: (YUpdateDecoderV2 on: aByteArray)
]

{ #category : 'accessing' }
YUpdate class >> maximumStructs [
	"How many structs an update may have, besides four for each of its bytes."

	^ MaximumStructs ifNil: [ 200000 ]
]

{ #category : 'accessing' }
YUpdate class >> maximumStructs: anInteger [
	"Set the limit for all updates. With nil it is the usual one again."

	MaximumStructs := anInteger
]

{ #category : 'converting' }
YUpdate class >> merge: aCollection [
	"Answer one update that does what all the updates in aCollection do. The updates may overlap, and stand in any order."

	aCollection size = 1 ifTrue: [ ^ aCollection anyOne ].
	^ (self merged: (aCollection collect: [ :each | self fromBytes: each ])) asBytes
]

{ #category : 'converting' }
YUpdate class >> mergeV2: aCollection [

	aCollection size = 1 ifTrue: [ ^ aCollection anyOne ].
	^ (self merged: (aCollection collect: [ :each | self fromBytesV2: each ])) asBytesV2
]

{ #category : 'converting' }
YUpdate class >> merged: aCollection [

	^ self
		  structs: (YUpdateMerger on: (aCollection collect: [ :each | each structs ])) structs
		  deletions: (YDeleteSet merge: (aCollection collect: [ :each | each deletions ]))
]

{ #category : 'instance creation' }
YUpdate class >> readFrom: aDecoder [

	| update |
	update := self structs: (self readStructsFrom: aDecoder) deletions: (YDeleteSet readFrom: aDecoder).
	aDecoder atEnd ifFalse: [ YDecodeError signal: 'There are bytes after the update' ].
	^ update
]

{ #category : 'reading' }
YUpdate class >> readItemOf: aClient clock: aClock info: info from: aDecoder [
	"The parent is there only when no neighbour tells it."

	| origin rightOrigin parent parentSub |
	info >= 128 ifTrue: [ origin := aDecoder readLeftId ].
	(info bitAnd: 64) > 0 ifTrue: [ rightOrigin := aDecoder readRightId ].
	info < 64 ifTrue: [
			parent := aDecoder readParentIsRoot
				          ifTrue: [ YRootName name: aDecoder readName ]
				          ifFalse: [ aDecoder readLeftId ].
			(info bitAnd: 32) > 0 ifTrue: [ parentSub := aDecoder readName ] ].
	{
		origin.
		rightOrigin.
		parent } do: [ :each |
		(each isNil or: [ each canBeKnownTo: aClient at: aClock ]) ifFalse: [ YDecodeError signal: 'An item refers to a later one' ] ].
	^ YItem
		  client: aClient
		  clock: aClock
		  origin: origin
		  rightOrigin: rightOrigin
		  parent: parent
		  parentSub: parentSub
		  content: (YContent readFrom: aDecoder ref: (info bitAnd: 31))
]

{ #category : 'reading' }
YUpdate class >> readStructOf: aClient clock: aClock from: aDecoder [

	| info kind struct |
	info := aDecoder readInfo.
	kind := info bitAnd: 31.
	kind = 10 ifTrue: [ ^ YSkip client: aClient clock: aClock length: aDecoder readUint ].
	struct := kind = 0
		          ifTrue: [ YGarbage client: aClient clock: aClock length: aDecoder readLength ]
		          ifFalse: [
				          self
					          readItemOf: aClient
					          clock: aClock
					          info: info
					          from: aDecoder ].
	struct length = 0 ifTrue: [ YDecodeError signal: 'A struct is empty' ].
	^ struct
]

{ #category : 'reading' }
YUpdate class >> readStructsFrom: aDecoder [
	"Answer the structs of all clients in a row. A few bytes can ask for any number of structs, as version 2 of the format writes repetitions only once. So there is a limit."

	| structs limit clients |
	structs := OrderedCollection new.
	limit := self maximumStructs + (4 * aDecoder remaining).
	clients := Set new.
	aDecoder readUint timesRepeat: [
			| count client clock |
			count := aDecoder readUint.
			structs size + count > limit ifTrue: [ YLimitError signal: 'The update has too many structs' ].
			client := aDecoder readClient.
			(clients includes: client) ifTrue: [ YDecodeError signal: 'The update has two parts for one client' ].
			clients add: client.
			clock := aDecoder readUint.
			count timesRepeat: [
					| struct |
					struct := self readStructOf: client clock: clock from: aDecoder.
					clock := struct endClock.
					clock > YValue maximumSafeInteger ifTrue: [ YDecodeError signal: 'A clock is out of range' ].
					structs add: struct ] ].
	^ structs
]

{ #category : 'converting' }
YUpdate class >> stateVectorOf: aByteArray [
	"Answer the bytes of the state vector that a new document has after the update."

	^ (self fromBytes: aByteArray) stateVector asBytes
]

{ #category : 'converting' }
YUpdate class >> stateVectorOfV2: aByteArray [

	^ (self fromBytesV2: aByteArray) stateVector asBytes
]

{ #category : 'instance creation' }
YUpdate class >> structs: aCollection deletions: aDeleteSet [

	^ self new setStructs: aCollection deletions: aDeleteSet
]

{ #category : 'converting' }
YUpdate class >> version1Of: aByteArray [
	"Answer the same update in version 1 of the format, when aByteArray is in version 2."

	^ (self fromBytesV2: aByteArray) asBytes
]

{ #category : 'converting' }
YUpdate class >> version2Of: aByteArray [
	"Answer the same update in version 2 of the format, when aByteArray is in version 1."

	^ (self fromBytes: aByteArray) asBytesV2
]

{ #category : 'converting' }
YUpdate >> asBytes [
	"Answer me in version 1 of the format."

	^ YUpdateEncoderV1 streamContents: [ :encoder | self writeOn: encoder ]
]

{ #category : 'converting' }
YUpdate >> asBytesV2 [
	"Answer me in version 2 of the format."

	^ YUpdateEncoderV2 streamContents: [ :encoder | self writeOn: encoder ]
]

{ #category : 'integration' }
YUpdate >> deleteIn: aTransaction [
	"Apply my deletions, and those that came too early. Answer the ones that still are, or nil."

	| early earlier |
	early := aTransaction delete: deletions.
	earlier := aTransaction store pendingDeletions.
	earlier ifNotNil: [
			| rest |
			rest := aTransaction delete: earlier.
			rest = earlier ifFalse: [ aTransaction beWithWaiting ].
			early := YDeleteSet merge: {
					         early.
					         rest } ].
	^ early isEmpty ifFalse: [ early ]
]

{ #category : 'accessing' }
YUpdate >> deletions [

	^ deletions
]

{ #category : 'accessing' }
YUpdate >> endClocks [
	"Answer for each client the clock behind its last element in me, gaps or not."

	| vector |
	vector := YStateVector new.
	structs do: [ :each | vector clockOf: each client put: each endClock ].
	^ vector
]

{ #category : 'accessing' }
YUpdate >> firstClocks [
	"Answer for each client the clock of its first element in me."

	| vector |
	vector := YStateVector new.
	structs do: [ :each | (vector includesClient: each client) ifFalse: [ vector clockOf: each client put: each clock ] ].
	^ vector
]

{ #category : 'integration' }
YUpdate >> integrateIn: aTransaction [
	"Put me into the document. What needs something that is not there yet is kept, and tried again when that has come."

	| store integrator hasArrived |
	store := aTransaction store.
	structs do: [ :each | each resolveRootIn: aTransaction document ].
	integrator := YIntegrator on: aTransaction.
	integrator integrate: structs.
	hasArrived := store hasMissingArrived.
	integrator hasRest ifTrue: [ store addPendingStructs: integrator restBytes missing: integrator missing ].
	store pendingDeletions: (self deleteIn: aTransaction).
	hasArrived ifFalse: [ ^ self ].
	aTransaction beWithWaiting.
	(self class fromBytesV2: store takePendingStructs) integrateIn: aTransaction
]

{ #category : 'printing' }
YUpdate >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: structs size;
		nextPutAll: ' structs, ';
		print: deletions;
		nextPut: $)
]

{ #category : 'initialization' }
YUpdate >> setStructs: aCollection deletions: aDeleteSet [

	structs := aCollection.
	deletions := aDeleteSet
]

{ #category : 'converting' }
YUpdate >> since: aStateVector [
	"Answer an update without the structs that aStateVector covers."

	| rest started |
	rest := OrderedCollection new.
	started := Set new.
	structs do: [ :each |
			(started includes: each client)
				ifTrue: [ rest add: each ]
				ifFalse: [
						| known |
						known := (aStateVector clockOf: each client) - each clock.
						(each isSkip or: [ known >= each length ]) ifFalse: [
								started add: each client.
								rest add: (known > 0
										 ifTrue: [ each withoutFirst: known ]
										 ifFalse: [ each ]) ] ] ].
	^ self class structs: rest deletions: deletions
]

{ #category : 'accessing' }
YUpdate >> stateVector [
	"Answer what a new document has after me. What comes behind a gap does not count."

	| vector |
	vector := YStateVector new.
	structs do: [ :each |
		(each isSkip not and: [ (vector clockOf: each client) = each clock ]) ifTrue: [ vector clockOf: each client put: each endClock ] ].
	^ vector
]

{ #category : 'accessing' }
YUpdate >> structs [

	^ structs
]

{ #category : 'writing' }
YUpdate >> writeOn: anEncoder [

	| parts |
	parts := OrderedCollection new.
	structs do: [ :each |
			(parts isNotEmpty and: [ parts last first client = each client ])
				ifTrue: [ parts last add: each ]
				ifFalse: [ parts add: (OrderedCollection with: each) ] ].
	anEncoder writeUint: parts size.
	parts do: [ :part |
			anEncoder
				writeUint: part size;
				writeClient: part first client;
				writeUint: part first clock.
			part do: [ :each | each writeOn: anEncoder from: 0 ] ].
	deletions writeOn: anEncoder
]
