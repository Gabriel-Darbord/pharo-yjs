"
I am several documents that send their updates to each other, when a test asks for it. A document can be disconnected, and gets what it missed when it is connected again.

```smalltalk
| group |
group := YTestGroup of: 2.
((group document: 1) getText: 'text') add: 'Hello'.
group flush.
((group document: 2) getText: 'text') string. ""'Hello'""
```

A document has the client id that is one less than its number, as in the tests of Yjs, which these tests follow.
"
Class {
	#name : 'YTestGroup',
	#superclass : 'Object',
	#instVars : [
		'documents',
		'online',
		'queues'
	],
	#category : 'Yjs-Tests-Support',
	#package : 'Yjs-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
YTestGroup class >> of: anInteger [
	"Answer a group with so many documents, all connected."

	^ self new setSize: anInteger
]

{ #category : 'accessing' }
YTestGroup >> arrays [

	^ documents collect: [ :each | each getArray: 'array' ]
]

{ #category : 'exchange' }
YTestGroup >> connect: anInteger [
	"The document and the others tell each other what they missed."

	| document |
	document := documents at: anInteger.
	(online includes: document) ifTrue: [ ^ self ].
	online do: [ :each |
			(self queueOf: each) add: (document asUpdateSince: each stateVectorBytes).
			(self queueOf: document) add: (each asUpdateSince: document stateVectorBytes) ].
	online add: document
]

{ #category : 'exchange' }
YTestGroup >> connectAll [

	documents withIndexDo: [ :each :index | self connect: index ]
]

{ #category : 'exchange' }
YTestGroup >> disconnect: anInteger [
	"The document gets nothing more, and forgets what was on its way."

	online remove: (documents at: anInteger).
	(queues at: anInteger) removeAll
]

{ #category : 'accessing' }
YTestGroup >> document: anInteger [

	^ documents at: anInteger
]

{ #category : 'accessing' }
YTestGroup >> documents [

	^ documents
]

{ #category : 'exchange' }
YTestGroup >> flush [
	"Deliver everything that is on its way."

	[ queues anySatisfy: [ :each | each isNotEmpty ] ] whileTrue: [
			documents
				with: queues
				do: [ :document :queue | [ queue isEmpty ] whileFalse: [ document applyUpdate: queue removeFirst origin: self ] ] ]
]

{ #category : 'accessing' }
YTestGroup >> maps [

	^ documents collect: [ :each | each getMap: 'map' ]
]

{ #category : 'exchange' }
YTestGroup >> queueOf: aDocument [

	^ queues at: (documents indexOf: aDocument)
]

{ #category : 'exchange' }
YTestGroup >> send: bytes from: aDocument origin: anObject [
	"What came from the others is not sent again."

	(anObject == self or: [ (online includes: aDocument) not ]) ifTrue: [ ^ self ].
	online do: [ :each | each == aDocument ifFalse: [ (self queueOf: each) add: bytes ] ]
]

{ #category : 'initialization' }
YTestGroup >> setSize: anInteger [

	documents := (0 to: anInteger - 1) collect: [ :each |
			             YDocument new
				             clientId: each;
				             yourself ].
	queues := documents collect: [ :each | OrderedCollection new ].
	online := documents asOrderedCollection.
	documents do: [ :each | each whenUpdatedDo: [ :event | self send: event update from: each origin: event origin ] ]
]

{ #category : 'accessing' }
YTestGroup >> texts [

	^ documents collect: [ :each | each getText: 'text' ]
]

{ #category : 'accessing' }
YTestGroup >> xmlElements [

	^ documents collect: [ :each | each getXmlElement: 'xml' ]
]
