"
I hold every struct of a document, a YStructList for each client.

I also keep what cannot be used yet: an update may arrive before another one that it needs. `pendingStructs` is an update with those structs, `pendingMissing` a YStateVector of the clocks that it waits for, and `pendingDeletions` a YDeleteSet of elements that are not there yet. The update is in version 2 of the format, as in Yjs.

Every transaction needs my state vector at its beginning and at its end, and a document can have many clients. So I keep the last one in `vector`, and in `grown` the clients that added something since.
"
Class {
	#name : 'YStructStore',
	#superclass : 'Object',
	#instVars : [
		'lists',
		'pendingStructs',
		'pendingMissing',
		'pendingDeletions',
		'vector',
		'grown'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'adding' }
YStructStore >> add: aStruct [

	grown add: aStruct client.
	^ (lists at: aStruct client ifAbsentPut: [ YStructList new ]) add: aStruct
]

{ #category : 'accessing - pending' }
YStructStore >> addPendingStructs: aByteArray missing: aStateVector [
	"Keep an update until the clocks in aStateVector have arrived."

	pendingStructs ifNil: [
			pendingStructs := aByteArray.
			^ pendingMissing := aStateVector ].
	aStateVector clientsAndClocksDo: [ :client :clock | pendingMissing noteMissing: client clock: clock ].
	pendingStructs := YUpdate mergeV2: {
			                  pendingStructs.
			                  aByteArray }
]

{ #category : 'enumerating' }
YStructStore >> clientsAndListsDo: aBlock [

	lists keysAndValuesDo: aBlock
]

{ #category : 'accessing' }
YStructStore >> clockOf: aClient [
	"Answer how many elements of aClient are here, which is the clock of its next one."

	^ (lists at: aClient ifAbsent: [ ^ 0 ]) endClock
]

{ #category : 'accessing' }
YStructStore >> deleteSet [
	"Answer all the elements that are deleted."

	| set |
	set := YDeleteSet new.
	lists keysAndValuesDo: [ :client :list |
			| start end |
			start := end := nil.
			list do: [ :struct |
					struct isDeleted
						ifTrue: [
								start ifNil: [ start := struct clock ].
								end := struct endClock ]
						ifFalse: [
								start ifNotNil: [ set addClient: client clock: start length: end - start ].
								start := nil ] ].
			start ifNotNil: [ set addClient: client clock: start length: end - start ] ].
	^ set
]

{ #category : 'accessing - pending' }
YStructStore >> hasMissingArrived [
	"Answer whether one of the clocks that the pending structs wait for is there."

	pendingMissing ifNil: [ ^ false ].
	pendingMissing clientsAndClocksDo: [ :client :clock | clock < (self clockOf: client) ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'initialization' }
YStructStore >> initialize [

	super initialize.
	lists := OrderedDictionary new.
	vector := YStateVector new.
	grown := Set new
]

{ #category : 'testing' }
YStructStore >> isWaiting [
	"Answer whether something arrived that needs something else first."

	^ pendingStructs isNotNil or: [ pendingDeletions isNotNil ]
]

{ #category : 'accessing' }
YStructStore >> itemAt: anId [
	"Answer the item that holds the element anId, or nil when there is none."

	| struct |
	anId clock < (self clockOf: anId client) ifFalse: [ ^ nil ].
	struct := self structAt: anId.
	^ struct isItem ifTrue: [ struct ]
]

{ #category : 'accessing' }
YStructStore >> listOf: aClient [
	"Answer the structs of aClient, or nil."

	^ lists at: aClient ifAbsent: [ nil ]
]

{ #category : 'accessing - pending' }
YStructStore >> pendingDeletions [

	^ pendingDeletions
]

{ #category : 'accessing' }
YStructStore >> pendingDeletions: aDeleteSet [

	pendingDeletions := aDeleteSet
]

{ #category : 'accessing - pending' }
YStructStore >> pendingMissing [

	^ pendingMissing
]

{ #category : 'accessing - pending' }
YStructStore >> pendingParts [
	"Answer the updates that hold what cannot be used yet."

	| parts |
	parts := OrderedCollection new.
	pendingDeletions ifNotNil: [ parts add: (YUpdate structs: #(  ) deletions: pendingDeletions) ].
	pendingStructs ifNotNil: [ parts add: (YUpdate fromBytesV2: pendingStructs) ].
	^ parts
]

{ #category : 'accessing - pending' }
YStructStore >> pendingStructs [

	^ pendingStructs
]

{ #category : 'adding' }
YStructStore >> replace: aStruct by: anotherStruct [

	| list |
	list := lists at: aStruct client.
	list at: (list indexOf: aStruct clock) put: anotherStruct
]

{ #category : 'accessing' }
YStructStore >> sharedStateVector [
	"Answer how much I have. The answer is the same object as long as nothing is added. So nobody may change it, and it does not change when I do."

	grown isEmpty ifTrue: [ ^ vector ].
	vector := vector copy.
	lists size = vector size
		ifTrue: [ grown do: [ :client | vector clockOf: client put: (self clockOf: client) ] ]
		ifFalse: [ lists keysDo: [ :client | vector clockOf: client put: (self clockOf: client) ] ].
	grown := Set new.
	^ vector
]

{ #category : 'accessing' }
YStructStore >> stateVector [
	"Answer a YStateVector of its own for whoever asks."

	^ self sharedStateVector copy
]

{ #category : 'accessing' }
YStructStore >> structAt: anId [
	"Answer the struct that holds the element anId."

	^ (lists at: anId client ifAbsent: [ YError signal: 'There is no element ' , anId printString ]) structAt: anId clock
]

{ #category : 'accessing' }
YStructStore >> structAt: anId followingRedone: aBoolean do: aBlock [
	"Evaluate aBlock with the struct that holds the element, and the number of elements before it in there. When an undo made a copy of the element, follow to the last copy if aBoolean says so."

	| id struct offset |
	id := anId.
	[
		struct := self structAt: id.
		offset := id clock - struct clock.
		aBoolean and: [ struct isItem and: [ struct redone isNotNil ] ] ] whileTrue: [ id := struct redone plus: offset ].
	^ aBlock value: struct value: offset
]

{ #category : 'splitting' }
YStructStore >> structEndingAt: anId in: aTransaction [

	^ (lists at: anId client) structEndingAt: anId clock in: aTransaction
]

{ #category : 'splitting' }
YStructStore >> structStartingAt: anId in: aTransaction [

	^ (lists at: anId client) structStartingAt: anId clock in: aTransaction
]

{ #category : 'enumerating' }
YStructStore >> structsDo: aBlock [

	lists valuesDo: [ :list | list do: aBlock ]
]

{ #category : 'accessing - pending' }
YStructStore >> takePendingStructs [
	"Answer the update that I kept, and forget it."

	| update |
	update := pendingStructs.
	pendingStructs := pendingMissing := nil.
	^ update
]

{ #category : 'writing' }
YStructStore >> writeStructsOn: anEncoder since: aStateVector [
	"Write the structs that somebody with aStateVector does not have, from the highest client to the lowest."

	| clients |
	clients := OrderedCollection new.
	lists keysDo: [ :client | (self clockOf: client) > (aStateVector clockOf: client) ifTrue: [ clients add: client ] ].
	anEncoder writeUint: clients size.
	(clients sort: [ :a :b | a > b ]) do: [ :client |
		(lists at: client) writeOn: anEncoder client: client since: (aStateVector clockOf: client) ]
]
