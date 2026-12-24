"
I put the structs of an update into a document, each after those that it needs.

The structs of one client stand in the update in their order, but a struct may need one of another client. Then it waits on `stack` while I take the other client first. What needs something that is neither in the document nor in the update goes to `rest`, with all that follows it, and `missing` tells which clocks have to arrive.

`queues` maps a client to a stream of its structs, and `order` holds the clients that I have not finished, the highest one last.

Reference: `encoding.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YIntegrator',
	#superclass : 'Object',
	#instVars : [
		'transaction',
		'store',
		'queues',
		'order',
		'stack',
		'rest',
		'missing'
	],
	#category : 'Yjs-Core-Document',
	#package : 'Yjs-Core',
	#tag : 'Document'
}

{ #category : 'instance creation' }
YIntegrator class >> on: aTransaction [

	^ self new setTransaction: aTransaction
]

{ #category : 'integration' }
YIntegrator >> after: aClient integrate: aStruct [
	"aStruct waits for one of aClient. Answer the next one of that client. If there is none, aStruct has to wait for another update."

	| queue |
	queue := queues at: aClient ifAbsent: [ nil ].
	(queue isNil or: [ queue atEnd ]) ifTrue: [
			self putAside: aStruct missing: aClient clock: (store clockOf: aClient).
			^ nil ].
	stack addLast: aStruct.
	^ queue next
]

{ #category : 'accessing' }
YIntegrator >> hasRest [
	"Answer whether something could not go into the document yet."

	^ rest isNotEmpty
]

{ #category : 'integration' }
YIntegrator >> integrate: aCollection [
	"Integrate the structs, those of the highest client first."

	| struct |
	aCollection do: [ :each | (queues at: each client ifAbsentPut: [ OrderedCollection new ]) addLast: each ].
	queues := queues collect: [ :each | each readStream ].
	order := queues keys asOrderedCollection sort.
	[ (struct := self nextStruct) isNotNil ] whileTrue: [ [ struct isNotNil ] whileTrue: [ struct := self integrateOne: struct ] ]
]

{ #category : 'integration' }
YIntegrator >> integrateOne: aStruct [
	"Integrate aStruct, unless it is known already. Answer a struct that has to go first, or nil. Yjs looks for the neighbours of a known struct too, and that may leave them cut in two, which one can see in the bytes of the document."

	| known |
	aStruct isSkip ifTrue: [ ^ nil ].
	known := (store clockOf: aStruct client) - aStruct clock.
	known < 0 ifTrue: [
			self putAside: aStruct missing: aStruct client clock: aStruct clock - 1.
			^ nil ].
	(aStruct missingClientIn: store) ifNotNil: [ :client |
		^ known < aStruct length ifTrue: [ self after: client integrate: aStruct ] ].
	aStruct resolveIn: transaction.
	known < aStruct length ifTrue: [ aStruct integrateIn: transaction from: known ].
	^ nil
]

{ #category : 'accessing' }
YIntegrator >> missing [

	^ missing
]

{ #category : 'integration' }
YIntegrator >> nextStruct [
	"Answer the struct to look at now: one that waited, or the next one of a client."

	stack isEmpty ifFalse: [ ^ stack removeLast ].
	[ order isEmpty ] whileFalse: [
			| queue |
			queue := queues at: order last ifAbsent: [ nil ].
			(queue isNotNil and: [ queue atEnd not ]) ifTrue: [ ^ queue next ].
			order removeLast ].
	^ nil
]

{ #category : 'integration' }
YIntegrator >> putAside: aStruct missing: aClient clock: aClock [
	"aStruct cannot go into the document, so neither can those that wait for it, nor what their clients made later."

	stack addLast: aStruct.
	missing noteMissing: aClient clock: aClock.
	stack do: [ :each |
			| queue |
			queue := queues removeKey: each client ifAbsent: [ #(  ) readStream ].
			rest at: each client put: ((OrderedCollection with: each)
					 addAllLast: queue upToEnd;
					 yourself) ].
	stack removeAll
]

{ #category : 'accessing' }
YIntegrator >> restBytes [
	"Answer an update with what could not go into the document yet."

	| structs |
	structs := OrderedCollection new.
	(rest keys asArray sort: [ :a :b | a > b ]) do: [ :client | structs addAllLast: (rest at: client) ].
	^ (YUpdate structs: structs deletions: YDeleteSet new) asBytesV2
]

{ #category : 'initialization' }
YIntegrator >> setTransaction: aTransaction [

	transaction := aTransaction.
	store := aTransaction store.
	queues := OrderedDictionary new.
	stack := OrderedCollection new.
	rest := OrderedDictionary new.
	missing := YStateVector new
]
