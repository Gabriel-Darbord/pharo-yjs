"
I tell what a transaction changed in one shared type, my `target`.

- `delta` tells what happened to its list, as a YDelta: keep so many elements, insert these, delete so many.
- `keys` maps each key that changed to a YKeyChange.
- `path` tells where the target is, seen from the type whose observer I was given to.

Ask me while the observer runs, or keep the answers: later the document has changed.

Reference: `YEvent.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YEvent',
	#superclass : 'Announcement',
	#instVars : [
		'target',
		'currentTarget',
		'transaction',
		'change',
		'keys',
		'delta'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'instance creation' }
YEvent class >> target: aType change: aChange transaction: aTransaction [

	^ self new setTarget: aType change: aChange transaction: aTransaction
]

{ #category : 'accessing' }
YEvent >> added [
	"Answer the items that came."

	^ self itemsSelect: [ :each | (self adds: each) and: [ each isDeleted not ] ]
]

{ #category : 'testing' }
YEvent >> adds: anItem [
	"Answer whether anItem came with the transaction."

	^ transaction adds: anItem
]

{ #category : 'private' }
YEvent >> changeAt: aString [
	"Answer a YKeyChange, or nil when the key is as it was before."

	| item before |
	item := target itemAt: aString.
	(self adds: item) ifFalse: [ ^ (self deletes: item) ifTrue: [ YKeyChange action: #delete oldValue: item content lastValue ] ].
	before := item left.
	[ before isNotNil and: [ self adds: before ] ] whileTrue: [ before := before left ].
	(before isNotNil and: [ self deletes: before ]) ifFalse: [
		^ (self deletes: item) ifFalse: [ YKeyChange action: #add oldValue: nil ] ].
	^ YKeyChange
		  action: ((self deletes: item)
				   ifTrue: [ #delete ]
				   ifFalse: [ #update ])
		  oldValue: before content lastValue
]

{ #category : 'accessing' }
YEvent >> changedKeys [
	"Answer the keys that were touched. Some may be as they were before: see keys."

	^ change keys
]

{ #category : 'private' }
YEvent >> checkTime [
	"When the observers are done, deleted content is thrown away and items are joined."

	transaction isOver ifTrue: [ YError signal: 'Ask an event for its changes while the observer runs' ]
]

{ #category : 'accessing' }
YEvent >> currentTarget [
	"Answer the type whose observer I was given to."

	^ currentTarget
]

{ #category : 'accessing' }
YEvent >> currentTarget: aType [

	currentTarget := aType
]

{ #category : 'accessing' }
YEvent >> deleted [
	"Answer the items that went."

	^ self itemsSelect: [ :each | (self deletes: each) and: [ (self adds: each) not ] ]
]

{ #category : 'testing' }
YEvent >> deletes: anItem [

	^ transaction deletes: anItem
]

{ #category : 'accessing' }
YEvent >> delta [
	"Answer a YDelta that tells what happened to the list. What it inserts stands in Arrays."

	^ delta ifNil: [
			  self checkTime.
			  delta := self listDelta ]
]

{ #category : 'accessing' }
YEvent >> isListChanged [
	"Answer whether elements of the list came or went."

	^ change isListChanged
]

{ #category : 'private' }
YEvent >> itemsSelect: aBlock [

	^ Array streamContents: [ :stream | target itemsDo: [ :each | (aBlock value: each) ifTrue: [ stream nextPut: each ] ] ]
]

{ #category : 'accessing' }
YEvent >> keys [
	"Answer a dictionary from each key that has another value now to a YKeyChange."

	^ keys ifNil: [
			  self checkTime.
			  keys := OrderedDictionary new.
			  change keys do: [ :key | (self changeAt: key) ifNotNil: [ :found | keys at: key put: found ] ].
			  keys ]
]

{ #category : 'private' }
YEvent >> listDelta [

	| result |
	result := YDelta new.
	change isListChanged ifFalse: [ ^ result ].
	target itemsDo: [ :each |
			each isDeleted
				ifTrue: [ ((self deletes: each) and: [ (self adds: each) not ]) ifTrue: [ result noteDeletion: each length ] ]
				ifFalse: [
						(self adds: each)
							ifTrue: [ result noteElements: each content values ]
							ifFalse: [ result noteRetention: each length ] ] ].
	^ result withoutLastRetention
]

{ #category : 'accessing' }
YEvent >> origin [

	^ transaction origin
]

{ #category : 'accessing' }
YEvent >> path [
	"Answer the keys and the positions that lead from the current target to the target."

	| path type |
	path := OrderedCollection new.
	type := target.
	[ type item isNil or: [ type == currentTarget ] ] whileFalse: [
			path addFirst: (type item parentSub ifNil: [ type parent indexOfItem: type item ]).
			type := type parent ].
	^ path asArray
]

{ #category : 'initialization' }
YEvent >> setTarget: aType change: aChange transaction: aTransaction [

	target := currentTarget := aType.
	change := aChange.
	transaction := aTransaction
]

{ #category : 'accessing' }
YEvent >> target [
	"Answer the type that changed."

	^ target
]

{ #category : 'accessing' }
YEvent >> transaction [

	^ transaction
]

{ #category : 'accessing' }
YEvent >> unitDelta [
	"Answer the same as delta, but count UTF-16 units. Only a text has characters that take two."

	^ self delta
]
