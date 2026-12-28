"
I am a group of changes of a document that belong together: observers hear of them once, and others receive them as one update.

`origin` is whatever the one who began me wants to say about where the changes come from. A provider uses itself, so that it does not send back what it received, and a YUndoManager follows some origins and not others. `isLocal` is false for changes that came from others.

`beforeState` and `afterState` are the YStateVectors at my beginning and end. `changes` maps a changed type to the keys that changed in it, where nil stands for its list.

Reference: `Transaction.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YTransaction',
	#superclass : 'Object',
	#instVars : [
		'document',
		'origin',
		'isLocal',
		'deleteSet',
		'beforeState',
		'afterState',
		'changes',
		'parentChanges',
		'itemsToMerge',
		'meta',
		'addedDocuments',
		'removedDocuments',
		'loadedDocuments',
		'needsFormattingCleanup',
		'isOver',
		'cutPairs',
		'isWithWaiting'
	],
	#category : 'Yjs-Core-Document',
	#package : 'Yjs-Core',
	#tag : 'Document'
}

{ #category : 'instance creation' }
YTransaction class >> on: aDocument origin: anObject isLocal: aBoolean [

	^ self new setDocument: aDocument origin: anObject isLocal: aBoolean
]

{ #category : 'subdocuments' }
YTransaction >> addSubdocument: aDocument [

	self addedDocuments add: aDocument.
	aDocument shouldLoad ifTrue: [ self loadSubdocument: aDocument ]
]

{ #category : 'subdocuments' }
YTransaction >> addedDocuments [

	^ addedDocuments ifNil: [ addedDocuments := OrderedCollection new ]
]

{ #category : 'enumerating' }
YTransaction >> addedStructsDo: aBlock [
	"Evaluate aBlock with the structs that came with me, and with those of the same clients that came since."

	afterState clientsAndClocksDo: [ :client :clock |
			| start list |
			start := beforeState clockOf: client.
			start = clock ifFalse: [
					list := self store listOf: client.
					list
						structsFrom: start
						length: list endClock - start
						in: self
						do: aBlock ] ]
]

{ #category : 'testing' }
YTransaction >> adds: aStruct [
	"Answer whether aStruct came with me."

	^ aStruct clock >= (beforeState clockOf: aStruct client)
]

{ #category : 'accessing' }
YTransaction >> afterState [
	"Answer the state vector at my end, or nil when I am not over."

	^ afterState
]

{ #category : 'initialization' }
YTransaction >> beRemote [
	"The changes come from another copy of the document."

	isLocal := false
]

{ #category : 'noting' }
YTransaction >> beWithWaiting [

	isWithWaiting := true
]

{ #category : 'accessing' }
YTransaction >> beforeState [

	^ beforeState
]

{ #category : 'accessing' }
YTransaction >> changes [
	"Answer a dictionary from each changed type to its YChange."

	^ changes
]

{ #category : 'ending' }
YTransaction >> collectGarbage [
	"Forget the content of what I deleted."

	self collectGarbageIn: deleteSet
]

{ #category : 'ending' }
YTransaction >> collectGarbageIn: aDeleteSet [

	aDeleteSet clientsAndRangesDo: [ :client :ranges |
			| list |
			list := self store listOf: client.
			ranges reverseDo: [ :range | list collectFrom: range clock to: range endClock in: document ] ]
]

{ #category : 'deleting' }
YTransaction >> delete: aDeleteSet [
	"Delete the elements of the set. Answer a set of those that are not in the document yet.
	A stranger may name the same elements over and over, so the ranges are joined first."

	| early store |
	early := YDeleteSet new.
	store := document store.
	(YDeleteSet merge: { aDeleteSet }) clientsAndRangesDo: [ :client :ranges |
			| list known |
			list := store listOf: client.
			known := store clockOf: client.
			ranges do: [ :range |
					| start |
					start := range clock max: known.
					range endClock > start ifTrue: [ early addClient: client clock: start length: range endClock - start ].
					range clock < known ifTrue: [ list deleteFrom: range clock to: range endClock in: self ] ] ].
	^ early
]

{ #category : 'accessing' }
YTransaction >> deleteSet [

	^ deleteSet
]

{ #category : 'testing' }
YTransaction >> deletes: aStruct [
	"Answer whether I deleted aStruct. Ask only when I am over."

	^ deleteSet includesStruct: aStruct
]

{ #category : 'accessing' }
YTransaction >> document [

	^ document
]

{ #category : 'ending' }
YTransaction >> end [
	"The changes are made. Tell those who want to know, then tidy up and tell the other copies."

	[
		deleteSet compact.
		afterState := self store sharedStateVector.
		self tellAll: self tellings readStream ] ensure: [
			self
				tidyUp;
				tellUpdate;
				tellSubdocuments ]
]

{ #category : 'noting' }
YTransaction >> forgetChangesOf: aType [

	changes removeKey: aType ifAbsent: [ ]
]

{ #category : 'testing' }
YTransaction >> hasChanges [
	"Answer whether others need an update for what I did."

	deleteSet isEmpty ifFalse: [ ^ true ].
	afterState clientsAndClocksDo: [ :client :clock | (beforeState clockOf: client) = clock ifFalse: [ ^ true ] ].
	^ false
]

{ #category : 'testing' }
YTransaction >> hasCutPairAt: aClock of: aClient [
	"Answer whether I cut a character in two in front of this element."

	^ cutPairs isNotNil and: [ cutPairs includes: (YId client: aClient clock: aClock) ]
]

{ #category : 'accessing' }
YTransaction >> insertions [
	"Answer the elements that I added, as a set of the same kind as the deleted ones."

	| set |
	set := YDeleteSet new.
	afterState clientsAndClocksDo: [ :client :clock |
			| start |
			start := beforeState clockOf: client.
			clock > start ifTrue: [ set addClient: client clock: start length: clock - start ] ].
	^ set
]

{ #category : 'testing' }
YTransaction >> isLocal [

	^ isLocal
]

{ #category : 'testing' }
YTransaction >> isOver [
	"Answer whether my observers are done, so that I may forget what I deleted."

	^ isOver
]

{ #category : 'testing' }
YTransaction >> isWithWaiting [
	"Answer whether something that had arrived too early could be used now. Then I changed more than what my origin asked for."

	^ isWithWaiting
]

{ #category : 'ending' }
YTransaction >> join [
	"Make one item of those that belong together."

	self
		joinDeleted;
		joinAdded;
		joinNoted
]

{ #category : 'ending' }
YTransaction >> joinAdded [

	afterState clientsAndClocksDo: [ :client :clock |
			| start list |
			start := beforeState clockOf: client.
			start = clock ifFalse: [
					list := self store listOf: client.
					list joinFromIndex: ((list indexOf: start) max: 2) to: list size ] ]
]

{ #category : 'ending' }
YTransaction >> joinDeleted [

	self joinDeletedIn: deleteSet
]

{ #category : 'ending' }
YTransaction >> joinDeletedIn: aDeleteSet [

	aDeleteSet clientsAndRangesDo: [ :client :ranges |
			| list |
			list := self store listOf: client.
			ranges reverseDo: [ :range | list joinFrom: range clock to: range endClock ] ]
]

{ #category : 'ending' }
YTransaction >> joinNoted [

	itemsToMerge reverseDo: [ :item |
			| list index |
			list := self store listOf: item client.
			index := list indexOf: item clock.
			(index < list size and: [ (list joinLeftOf: index + 1) > 1 ]) ifFalse: [ index > 1 ifTrue: [ list joinLeftOf: index ] ] ]
]

{ #category : 'subdocuments' }
YTransaction >> loadSubdocument: aDocument [

	(self loadedDocuments includes: aDocument) ifFalse: [ loadedDocuments add: aDocument ]
]

{ #category : 'subdocuments' }
YTransaction >> loadedDocuments [

	^ loadedDocuments ifNil: [ loadedDocuments := OrderedCollection new ]
]

{ #category : 'noting' }
YTransaction >> mergeLater: anItem [
	"Try at my end whether anItem can be joined with its neighbours."

	itemsToMerge add: anItem
]

{ #category : 'accessing' }
YTransaction >> meta [
	"Answer a dictionary for whatever others want to note about me."

	^ meta ifNil: [ meta := Dictionary new ]
]

{ #category : 'noting' }
YTransaction >> needFormattingCleanup [

	needsFormattingCleanup := true
]

{ #category : 'noting' }
YTransaction >> noteChange: aString of: aType [
	"Note that the key aString of aType changed, or with nil its list. Nobody needs to hear of a type that is new itself."

	| item |
	item := aType item.
	(item isNil or: [ item isDeleted not and: [ (self adds: item) not ] ]) ifTrue: [
		(changes at: aType ifAbsentPut: [ YChange new ]) add: aString ]
]

{ #category : 'noting' }
YTransaction >> noteCutPairAt: anId [
	"A character of two units was cut in two, and anId names its second half. Observers count it as the one character that it was."

	cutPairs ifNil: [ cutPairs := Set new ].
	cutPairs add: anId
]

{ #category : 'noting' }
YTransaction >> noteEvent: anEvent in: aType [

	(parentChanges at: aType ifAbsentPut: [ OrderedCollection new ]) add: anEvent
]

{ #category : 'accessing' }
YTransaction >> origin [

	^ origin
]

{ #category : 'accessing' }
YTransaction >> parentChanges [
	"Answer a dictionary from each type with a change in it, or in a type inside of it, to the YEvents."

	^ parentChanges
]

{ #category : 'subdocuments' }
YTransaction >> removeSubdocument: aDocument [
	"A document that came and went within me was never there."

	self addedDocuments remove: aDocument ifAbsent: [ self removedDocuments add: aDocument ]
]

{ #category : 'subdocuments' }
YTransaction >> removedDocuments [

	^ removedDocuments ifNil: [ removedDocuments := OrderedCollection new ]
]

{ #category : 'initialization' }
YTransaction >> setDocument: aDocument origin: anObject isLocal: aBoolean [

	document := aDocument.
	origin := anObject.
	isLocal := aBoolean.
	deleteSet := YDeleteSet new.
	beforeState := aDocument store sharedStateVector.
	changes := OrderedIdentityDictionary new.
	parentChanges := OrderedIdentityDictionary new.
	itemsToMerge := OrderedCollection new.
	needsFormattingCleanup := false.
	isWithWaiting := false.
	isOver := false
]

{ #category : 'accessing' }
YTransaction >> store [

	^ document store
]

{ #category : 'enumerating' }
YTransaction >> structsIn: aDeleteSet do: aBlock [
	"Evaluate aBlock with the structs of the elements in aDeleteSet. Structs that belong to it only in part are cut."

	aDeleteSet clientsAndRangesDo: [ :client :ranges |
			(self store listOf: client) ifNotNil: [ :list |
					ranges do: [ :range |
							list
								structsFrom: range clock
								length: range length
								in: self
								do: aBlock ] ] ]
]

{ #category : 'ending' }
YTransaction >> tellAll: aStream [
	"An error in an observer must not keep the others from hearing of the change."

	[ [ aStream atEnd ] whileFalse: [ aStream next value ] ] ifCurtailed: [ self tellAll: aStream ]
]

{ #category : 'ending' }
YTransaction >> tellParents [
	"Tell those who follow a type with all that is inside of it."

	self tellAll: (parentChanges associations collect: [ :each | [ each key tellInside: each value in: self ] ]) readStream
]

{ #category : 'ending' }
YTransaction >> tellSubdocuments [

	(addedDocuments isNil and: [ removedDocuments isNil and: [ loadedDocuments isNil ] ]) ifTrue: [ ^ self ].
	self addedDocuments do: [ :each | document adoptSubdocument: each ].
	self removedDocuments do: [ :each | document dropSubdocument: each ].
	document
		tell: YSubdocumentsChanged
		in: self
		with: [ :event | event added: addedDocuments removed: removedDocuments loaded: self loadedDocuments ].
	removedDocuments do: [ :each | each destroy ]
]

{ #category : 'ending' }
YTransaction >> tellUpdate [

	self hasChanges ifFalse: [ ^ self ].
	deleteSet compact.
	document
		tell: YDocumentUpdated
		in: self
		with: [ :event | event update: (YUpdateEncoderV1 streamContents: [ :encoder | self writeOn: encoder ]) ];
		tell: YDocumentUpdatedV2
		in: self
		with: [ :event | event update: (YUpdateEncoderV2 streamContents: [ :encoder | self writeOn: encoder ]) ]
]

{ #category : 'ending' }
YTransaction >> tellings [
	"Answer a block for each thing to tell. More are added while they are evaluated."

	| tellings |
	tellings := OrderedCollection new.
	changes keysAndValuesDo: [ :type :change | tellings add: [ type isDeleted ifFalse: [ type noteChange: change in: self ] ] ].
	tellings
		add: [ self tellParents ];
		add: [ document tell: YTransactionEnded in: self ];
		add: [ needsFormattingCleanup ifTrue: [ YTextCleaner cleanAfter: self ] ].
	^ tellings
]

{ #category : 'ending' }
YTransaction >> tidyUp [

	isOver := true.
	document isCollecting ifTrue: [ self collectGarbage ].
	document isJoining ifTrue: [ self join ].
	document checkClientIdAfter: self.
	document tell: YTransactionCleaned in: self
]

{ #category : 'writing' }
YTransaction >> writeOn: anEncoder [
	"Write what I changed as an update."

	self store writeStructsOn: anEncoder since: beforeState.
	deleteSet writeOn: anEncoder
]
