"
I am a test with several documents that exchange their updates, and with assertions that compare content with its JSON.
"
Class {
	#name : 'YTestCase',
	#superclass : 'TestCase',
	#instVars : [
		'group'
	],
	#category : 'Yjs-Tests-Support',
	#package : 'Yjs-Tests',
	#tag : 'Support'
}

{ #category : 'testing' }
YTestCase class >> isAbstract [

	^ self == YTestCase
]

{ #category : 'asserting' }
YTestCase >> assert: aDelta isDelta: aString [

	self assert: aDelta asJsonValue isJson: aString
]

{ #category : 'asserting' }
YTestCase >> assert: anObject isJson: aString [
	"anObject is a value or a shared type. The order of the keys does not count."

	self assert: (self jsonOf: anObject) equals: (self jsonOf: (YJsonReader valueFrom: aString))
]

{ #category : 'asserting' }
YTestCase >> assertAllSame [
	"Every document has the same content, the same state vector and the same deleted elements after all updates have arrived."

	| first |
	group
		connectAll;
		flush.
	first := group document: 1.
	group documents allButFirstDo: [ :each |
			self assert: each stateVector equals: first stateVector.
			self assert: (YSnapshot of: each) equals: (YSnapshot of: first).
			self assert: (self jsonOf: each asPlainValue) equals: (self jsonOf: first asPlainValue) ].
	group documents do: [ :each | self deny: each isWaiting ]
]

{ #category : 'accessing' }
YTestCase >> groupOf: anInteger [

	^ group := YTestGroup of: anInteger
]

{ #category : 'accessing' }
YTestCase >> jsonOf: anObject [
	"Answer the JSON of anObject, with the keys of its dictionaries sorted, so that two texts can be compared."

	^ YJsonWriter stringFrom: (self sorted: anObject)
]

{ #category : 'accessing' }
YTestCase >> robot [
	"A character that takes two UTF-16 units."

	^ String with: (Character value: 16r1F47E)
]

{ #category : 'accessing' }
YTestCase >> sorted: anObject [

	| plain |
	plain := anObject asYjsPlainValue.
	plain isDictionary ifTrue: [
			| sorted |
			sorted := OrderedDictionary new.
			plain keys sorted do: [ :key | sorted at: key put: (self sorted: (plain at: key)) ].
			^ sorted ].
	^ plain isArray
		  ifTrue: [ plain collect: [ :each | self sorted: each ] ]
		  ifFalse: [ plain ]
]
