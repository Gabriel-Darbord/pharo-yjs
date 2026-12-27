"
I measure what it costs to ask who wrote and who removed a text that many people edited. I invent the people and the text. In each of `rounds` rounds everybody comes once, as a new client under the same label, makes some edits and leaves. A third of the edits remove something.

```
(YAuthorsMeasure users: 100 edits: 100000) measure
```

I compare two ways to find who removed an element: to look into the deletions of each label, as YPermanentUserData does, and one YDeletionIndex for all of them.

"
Class {
	#name : 'YAuthorsMeasure',
	#superclass : 'Object',
	#instVars : [
		'userCount',
		'editCount',
		'rounds',
		'random',
		'before',
		'update'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YAuthorsMeasure class >> users: anInteger edits: anotherInteger [

	^ self new setUsers: anInteger edits: anotherInteger
]

{ #category : 'private' }
YAuthorsMeasure >> check: aPermanentUserData against: anIndex for: ids [

	ids do: [ :each |
			(aPermanentUserData labelsOfDeleted: each) asSet = (anIndex labelsOfDeleted: each) asSet ifFalse: [
				self error: 'The two ways differ' ] ]
]

{ #category : 'private' }
YAuthorsMeasure >> deletedIdsIn: aDocument [

	^ Array streamContents: [ :stream |
			  (aDocument getText: 'text') itemsDo: [ :each |
				  each isDeleted ifTrue: [ stream nextPut: (YId client: each client clock: each clock) ] ] ]
]

{ #category : 'running' }
YAuthorsMeasure >> edit: aText times: anInteger [
	"People stay near the place where they began."

	| place |
	place := (random below: aText size + 1) + 1.
	anInteger timesRepeat: [
			((random chance: 33) and: [ place + 5 < aText size ])
				ifTrue: [ aText removeFrom: place to: place + (random below: 5) ]
				ifFalse: [
						aText insert: (random oneOf: #( 'one ' 'two ' 'three ' 'four ' )) at: place.
						place := place + (random below: 12) min: aText size + 1 ] ]
]

{ #category : 'measuring' }
YAuthorsMeasure >> measure [
	"Answer a dictionary: times in milliseconds, memory in bytes, and the time of one question in microseconds. Each question asks for one element that was removed."

	| document people index ids result |
	self run.
	result := OrderedDictionary new.
	result
		at: 'read the document' put: (self millisecondsOf: [ document := self newDocument ]);
		at: 'read the labels' put: (self millisecondsOf: [ people := YPermanentUserData on: document ]).
	ids := self deletedIdsIn: document.
	result
		at: 'bytes' put: update size;
		at: 'removed items' put: ids size;
		at: 'compare two revisions'
		put: (self millisecondsOf: [ YTextComparison of: (document getText: 'text') since: before people: people ]);
		at: 'compare without labels'
		put: (self millisecondsOf: [ YTextComparison of: (document getText: 'text') since: before people: nil ]);
		at: 'build the index' put: (self millisecondsOf: [ index := YDeletionIndex on: people ]);
		at: 'memory of the labels' put: (self memoryOf: [ YPermanentUserData on: document ]);
		at: 'memory of the index' put: (self memoryOf: [ YDeletionIndex on: people ]);
		at: 'ask each label' put: (self microsecondsOfAsking: people for: ids);
		at: 'ask the index' put: (self microsecondsOfAsking: index for: ids).
	self check: people against: index for: ids.
	^ result
]

{ #category : 'private' }
YAuthorsMeasure >> memoryOf: aBlock [
	"The memory of an image goes up and down by itself, so make ten."

	| start made |
	start := self usedMemory.
	made := (1 to: 10) collect: [ :each | aBlock value ].
	^ self usedMemory - start // made size
]

{ #category : 'private' }
YAuthorsMeasure >> microsecondsOfAsking: anObject for: ids [

	| time |
	time := [ ids do: [ :each | anObject labelsOfDeleted: each ] ] timeToRun.
	^ (time asMilliSeconds * 1000 / ids size) asFloat round: 2
]

{ #category : 'private' }
YAuthorsMeasure >> millisecondsOf: aBlock [

	^ aBlock timeToRun asMilliSeconds
]

{ #category : 'running' }
YAuthorsMeasure >> newDocument [

	| document |
	document := YDocument new isCollecting: false.
	document applyUpdate: update.
	^ document
]

{ #category : 'running' }
YAuthorsMeasure >> run [
	"Write the text, and answer the update of the whole document. `before` is the state after half of the rounds."

	update := YDocument new asUpdate.
	1 to: rounds do: [ :round |
			1 to: userCount do: [ :user | self visitOf: 'user ' , user printString in: round ].
			round = (rounds // 2) ifTrue: [ before := YSnapshot of: self newDocument ] ].
	^ update
]

{ #category : 'initialization' }
YAuthorsMeasure >> setUsers: anInteger edits: anotherInteger [

	userCount := anInteger.
	editCount := anotherInteger.
	rounds := 10.
	random := YJudgeRandom seed: 1
]

{ #category : 'private' }
YAuthorsMeasure >> usedMemory [

	3 timesRepeat: [ Smalltalk garbageCollect ].
	^ Smalltalk vm oldSpace - Smalltalk vm freeOldSpaceSize
]

{ #category : 'running' }
YAuthorsMeasure >> visitOf: aString in: round [

	| document people |
	document := self newDocument.
	document clientId: (random below: 16rFFFFFFFF).
	people := YPermanentUserData on: document.
	people mapTo: aString.
	self edit: (document getText: 'text') times: editCount // rounds // userCount.
	people stop.
	update := document asUpdate
]
