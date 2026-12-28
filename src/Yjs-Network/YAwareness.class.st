"
I know who is here: each copy of a document has a state, such as the name of its user and the place of their cursor, and I hold my own and those of the others. Nothing of it goes into the document.

```smalltalk
| here there |
here := YAwareness on: YDocument new.
there := YAwareness on: YDocument new.
here whenUpdatedDo: [ :event | there applyUpdate: (here updateFor: event clients) ].
here localStateAt: 'name' put: 'Ada'.
(there stateOf: here clientId) at: 'name'. ""'Ada'""
```

A state is a value that JSON can hold, and its clock grows each time it is told. Who says nothing for `timeout` milliseconds is gone, so a state is told again before that. Somebody has to send me `refresh` every few seconds for both: a client and a server of Yjs-Network do.

Reference: `awareness.js` of y-protocols 1.0.7 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YAwareness',
	#superclass : 'Object',
	#instVars : [
		'document',
		'clientId',
		'states',
		'clocks',
		'times',
		'clock',
		'timeout',
		'maximumStates',
		'announcer'
	],
	#category : 'Yjs-Network-Awareness',
	#package : 'Yjs-Network',
	#tag : 'Awareness'
}

{ #category : 'instance creation' }
YAwareness class >> on: aDocument [
	"The new awareness says that its copy is here, with an empty state."

	^ self new
		  setDocument: aDocument;
		  yourself
]

{ #category : 'updates' }
YAwareness >> applyUpdate: aByteArray [

	self applyUpdate: aByteArray origin: nil
]

{ #category : 'updates' }
YAwareness >> applyUpdate: aByteArray origin: anObject [
	"Take the states that are newer than those I know. Bytes that are no states are a YDecodeError, and change nothing.

	A client that was gone and comes back is `added`. In y-protocols it is `updated`, so that its server does not notice whose it is."

	| added updated changed removed |
	added := OrderedCollection new.
	updated := OrderedCollection new.
	changed := OrderedCollection new.
	removed := OrderedCollection new.
	document critical: [
			(self newsIn: aByteArray) do: [ :each |
					| client state previous |
					client := each first.
					state := each last.
					previous := self stateOf: client.
					(self isNews: client clock: each second isGone: state isNil) ifTrue: [
							(state isNil and: [ client = clientId and: [ previous isNotNil ] ])
								ifTrue: [ "Somebody says that I am gone. I am not, and a newer clock says so."
								self note: previous of: client clock: each second + 1 ]
								ifFalse: [ self note: state of: client clock: each second ].
							state ifNil: [ previous ifNotNil: [ removed add: client ] ] ifNotNil: [
									previous ifNil: [ added add: client ] ifNotNil: [
											updated add: client.
											(self is: previous sameAs: state) ifFalse: [ changed add: client ] ] ] ] ].
			self
				tellAdded: added
				updated: updated
				changed: changed
				removed: removed
				origin: anObject ]
]

{ #category : 'updates' }
YAwareness >> asUpdate [
	"Answer all states as bytes for another copy."

	^ self updateFor: self clients
]

{ #category : 'accessing' }
YAwareness >> clientId [
	"Answer the number that my own state goes under, the one that the document had when I was made."

	^ clientId
]

{ #category : 'accessing' }
YAwareness >> clients [
	"Answer the numbers of all who are here."

	^ document critical: [ states keys asArray ]
]

{ #category : 'accessing' }
YAwareness >> clock: aBlock [
	"aBlock answers the time in milliseconds. What is known was told just now."

	clock := aBlock.
	times keys do: [ :each | times at: each put: clock value ]
]

{ #category : 'accessing' }
YAwareness >> clockOf: anInteger [
	"Answer how often a client told its state, or nil when it is not known."

	^ clocks at: anInteger ifAbsent: [ nil ]
]

{ #category : 'accessing' }
YAwareness >> document [

	^ document
]

{ #category : 'private' }
YAwareness >> forgetBefore: aTime [
	"The clocks of those who are gone since long are not needed any more."

	times keys
		select: [ :each | (times at: each) < aTime and: [ each ~= clientId and: [ (states includesKey: each) not ] ] ]
		thenDo: [ :each |
				times removeKey: each.
				clocks removeKey: each ]
]

{ #category : 'initialization' }
YAwareness >> initialize [

	super initialize.
	states := OrderedDictionary new.
	clocks := Dictionary new.
	times := Dictionary new.
	clock := [ DateAndTime now asUnixTime * 1000 ].
	timeout := 30000.
	maximumStates := 10000.
	announcer := Announcer new
]

{ #category : 'private' }
YAwareness >> is: aValue sameAs: anotherValue [
	"Compare what two states hold."

	(aValue isDictionary and: [ anotherValue isDictionary ]) ifTrue: [
			^ aValue size = anotherValue size and: [
					  aValue keys allSatisfy: [ :key |
						  (anotherValue includesKey: key) and: [ self is: (aValue at: key) sameAs: (anotherValue at: key) ] ] ] ].
	(aValue isArray and: [ anotherValue isArray ]) ifTrue: [
			^ aValue size = anotherValue size and: [
				  (1 to: aValue size) allSatisfy: [ :index | self is: (aValue at: index) sameAs: (anotherValue at: index) ] ] ].
	^ aValue = anotherValue
]

{ #category : 'private' }
YAwareness >> isNews: anInteger clock: aClock isGone: aBoolean [
	"Answer whether this clock of a client is newer than what I know. When somebody notices that a client is gone, they say so under the same clock."

	| known |
	known := clocks at: anInteger ifAbsent: [
			         clocks size >= maximumStates ifTrue: [ YLimitError signal: 'There are too many clients' ].
			         0 ].
	^ known < aClock or: [ aBoolean and: [ known = aClock and: [ states includesKey: anInteger ] ] ]
]

{ #category : 'changing' }
YAwareness >> leave [
	"Say that my own copy goes away."

	self localState ifNotNil: [ self localState: nil ]
]

{ #category : 'accessing' }
YAwareness >> localState [
	"Answer what I say of my own copy, or nil when it says that it is gone."

	^ self stateOf: clientId
]

{ #category : 'changing' }
YAwareness >> localState: anObject [
	"Say something about my own copy, or with nil that it goes away."

	| state previous |
	state := YValue jsonFrom: anObject.
	document critical: [
			previous := self localState.
			self note: state of: clientId clock: (clocks at: clientId ifPresent: [ :last | last + 1 ] ifAbsent: [ 0 ]).
			self
				tellAdded: previous isNil & state isNotNil
				updated: previous isNotNil & state isNotNil
				removed: state isNil
				isDifferent: (self is: previous sameAs: state) not ]
]

{ #category : 'changing' }
YAwareness >> localStateAt: aString put: anObject [
	"Change one part of my own state. The other copies get all of it."

	| state |
	state := self localState ifNil: [ ^ anObject ].
	self localState: (state copy
			 at: aString put: anObject;
			 yourself).
	^ anObject
]

{ #category : 'accessing' }
YAwareness >> maximumStates [
	"Answer how many clients I know at most."

	^ maximumStates
]

{ #category : 'accessing' }
YAwareness >> maximumStates: anInteger [

	maximumStates := anInteger
]

{ #category : 'private' }
YAwareness >> newsIn: aByteArray [
	"Answer for each state that is news its client, its clock and its value. The others are not read further: every client of y-websocket sends each state back that it gets, so a server hears most of them many times."

	| reader news |
	reader := YReader on: aByteArray.
	news := OrderedCollection new.
	reader readUint timesRepeat: [
			| client stateClock text |
			client := reader readUint.
			stateClock := reader readUint.
			text := reader readString.
			(self isNews: client clock: stateClock isGone: text trimBoth = 'null') ifTrue: [
					news add: {
							client.
							stateClock.
							(YJsonReader valueFrom: text) } ] ].
	^ news
]

{ #category : 'private' }
YAwareness >> note: aState of: anInteger clock: aClock [

	aState ifNil: [ states removeKey: anInteger ifAbsent: [ ] ] ifNotNil: [ states at: anInteger put: aState ].
	clocks at: anInteger put: aClock.
	times at: anInteger put: clock value
]

{ #category : 'printing' }
YAwareness >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: states size;
		nextPutAll: ' here)'
]

{ #category : 'changing' }
YAwareness >> refresh [
	"Tell my own state again when it gets old, and forget those who said nothing for too long."

	| now |
	now := clock value.
	document critical: [
			(self localState isNotNil and: [ now - (times at: clientId) >= (timeout / 2) ]) ifTrue: [ self renew ].
			self removeAll: (states keys select: [ :each | each ~= clientId and: [ now - (times at: each) >= timeout ] ]) origin: #timeout.
			self forgetBefore: now - (timeout * 10) ]
]

{ #category : 'changing' }
YAwareness >> removeAll: aCollection origin: anObject [
	"These clients are gone. The others get to know it."

	document critical: [
			| gone |
			gone := aCollection select: [ :each | states includesKey: each ].
			gone do: [ :each |
					states removeKey: each.
					each = clientId ifTrue: [ self note: nil of: each clock: (clocks at: each) + 1 ] ].
			self
				tellAdded: #(  )
				updated: #(  )
				changed: #(  )
				removed: gone
				origin: anObject ]
]

{ #category : 'changing' }
YAwareness >> renew [
	"Tell my own state again, under a newer clock."

	self localState ifNotNil: [ :state | self localState: state ]
]

{ #category : 'initialization' }
YAwareness >> setDocument: aDocument [

	document := aDocument.
	clientId := aDocument clientId.
	self localState: OrderedDictionary new
]

{ #category : 'accessing' }
YAwareness >> stateOf: anInteger [
	"Answer the state of a client, or nil when it is not here."

	^ states at: anInteger ifAbsent: [ nil ]
]

{ #category : 'accessing' }
YAwareness >> states [
	"Answer a copy of all states, by the number of their client."

	^ document critical: [ states copy ]
]

{ #category : 'events' }
YAwareness >> stopTelling: anObject [
	"End the subscriptions of anObject."

	announcer unsubscribe: anObject
]

{ #category : 'private' }
YAwareness >> tell: anEventClass added: added updated: updated removed: removed origin: anObject [

	announcer announce: (anEventClass
			 awareness: self
			 added: added
			 updated: updated
			 removed: removed
			 origin: anObject)
]

{ #category : 'private' }
YAwareness >> tellAdded: added updated: updated changed: changed removed: removed origin: anObject [

	(added isEmpty and: [ removed isEmpty ]) ifTrue: [
			updated ifEmpty: [ ^ self ].
			changed ifEmpty: [
					^ self
						  tell: YAwarenessUpdated
						  added: added
						  updated: updated
						  removed: removed
						  origin: anObject ] ].
	self
		tell: YAwarenessChanged
		added: added
		updated: changed
		removed: removed
		origin: anObject;
		tell: YAwarenessUpdated
		added: added
		updated: updated
		removed: removed
		origin: anObject
]

{ #category : 'private' }
YAwareness >> tellAdded: isAdded updated: isUpdated removed: isRemoved isDifferent: isDifferent [

	| mine |
	mine := { clientId }.
	self
		tellAdded: (isAdded
				 ifTrue: [ mine ]
				 ifFalse: [ #(  ) ])
		updated: (isUpdated
				 ifTrue: [ mine ]
				 ifFalse: [ #(  ) ])
		changed: ((isUpdated and: [ isDifferent ])
				 ifTrue: [ mine ]
				 ifFalse: [ #(  ) ])
		removed: (isRemoved
				 ifTrue: [ mine ]
				 ifFalse: [ #(  ) ])
		origin: #local
]

{ #category : 'accessing' }
YAwareness >> timeout [
	"Answer after how many milliseconds a client that says nothing is gone."

	^ timeout
]

{ #category : 'accessing' }
YAwareness >> timeout: aNumber [

	timeout := aNumber
]

{ #category : 'updates' }
YAwareness >> updateFor: aCollection [
	"Answer the states of these clients as bytes for the other copies."

	^ self updateFor: aCollection states: [ :each | self stateOf: each ]
]

{ #category : 'private' }
YAwareness >> updateFor: aCollection states: aBlock [

	^ document critical: [
			  YWriter streamContents: [ :writer |
					  | known |
					  known := aCollection select: [ :each | clocks includesKey: each ].
					  writer writeUint: known size.
					  known do: [ :each |
							  writer
								  writeUint: each;
								  writeUint: (clocks at: each);
								  writeString: (YJsonWriter stringFrom: (aBlock value: each)) ] ] ]
]

{ #category : 'updates' }
YAwareness >> updateWithout: aCollection [
	"Answer bytes that tell the other copies that these clients are gone, though I still know them."

	^ self updateFor: aCollection states: [ :each | nil ]
]

{ #category : 'events' }
YAwareness >> whenChangedDo: aBlock [
	"Evaluate aBlock with a YAwarenessChanged when somebody comes, goes or says something else."

	^ announcer when: YAwarenessChanged do: aBlock for: aBlock receiver
]

{ #category : 'events' }
YAwareness >> whenChangedDo: aBlock for: anObject [
	"The subscription belongs to anObject, which ends it with stopTelling:."

	^ announcer when: YAwarenessChanged do: aBlock for: anObject
]

{ #category : 'events' }
YAwareness >> whenUpdatedDo: aBlock [
	"Evaluate aBlock with a YAwarenessUpdated each time that somebody tells a state, also the same as before."

	^ announcer when: YAwarenessUpdated do: aBlock for: aBlock receiver
]

{ #category : 'events' }
YAwareness >> whenUpdatedDo: aBlock for: anObject [

	^ announcer when: YAwarenessUpdated do: aBlock for: anObject
]
