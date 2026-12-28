"
I test who is here. The first test follows `awareness.test.js` of y-protocols 1.0.7 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YAwarenessTest',
	#superclass : 'TestCase',
	#instVars : [
		'time'
	],
	#category : 'Yjs-Network-Tests',
	#package : 'Yjs-Network-Tests'
}

{ #category : 'running' }
YAwarenessTest >> awarenessOf: anInteger [

	| document |
	document := YDocument new.
	document clientId: anInteger.
	^ (YAwareness on: document)
		  clock: [ time ];
		  yourself
]

{ #category : 'running' }
YAwarenessTest >> setUp [

	super setUp.
	time := 0
]

{ #category : 'tests' }
YAwarenessTest >> testAwareness [

	| one two changesHere changesThere |
	one := self awarenessOf: 0.
	two := self awarenessOf: 1.
	changesHere := OrderedCollection new.
	changesThere := OrderedCollection new.
	one whenUpdatedDo: [ :event | two applyUpdate: (one updateFor: event clients) origin: #custom ].
	one whenChangedDo: [ :event |
			changesHere add: {
					event added.
					event updated.
					event removed.
					event origin } ].
	two whenChangedDo: [ :event |
			changesThere add: {
					event added.
					event updated.
					event removed.
					event origin } ].
	one localState: { ('x' -> 3) } asDictionary.
	self assert: ((two stateOf: 0) at: 'x') equals: 3.
	self assert: (two clockOf: 0) equals: 1.
	self assert: changesThere removeLast equals: {
			#( 0 ).
			#(  ).
			#(  ).
			#custom }.
	self assert: changesHere removeLast equals: {
			#(  ).
			#( 0 ).
			#(  ).
			#local }.
	one localState: { ('x' -> 4) } asDictionary.
	self assert: ((two stateOf: 0) at: 'x') equals: 4.
	self assert: changesHere removeLast equals: {
			#(  ).
			#( 0 ).
			#(  ).
			#local }.
	self assert: changesThere removeLast equals: {
			#(  ).
			#( 0 ).
			#(  ).
			#custom }.
	one localState: { ('x' -> 4) } asDictionary.
	self assertEmpty: changesHere.
	self assertEmpty: changesThere.
	self assert: (two clockOf: 0) equals: 3.
	one localState: nil.
	self assert: changesThere removeLast third equals: #( 0 ).
	self assert: changesHere removeLast third equals: #( 0 ).
	self assert: (one stateOf: 0) isNil
]

{ #category : 'tests' }
YAwarenessTest >> testBadBytesChangeNothing [

	| awareness |
	awareness := self awarenessOf: 1.
	self should: [ awareness applyUpdate: #[ 2 5 1 2 123 125 6 1 9 123 ] ] raise: YDecodeError.
	self should: [ awareness applyUpdate: #[ 1 5 1 2 123 123 ] ] raise: YDecodeError.
	self assert: awareness clients equals: #( 1 )
]

{ #category : 'tests' }
YAwarenessTest >> testBytes [
	"y-protocols writes the same for these states."

	| awareness |
	awareness := self awarenessOf: 300.
	awareness localState: { ('name' -> 'Zoé') } asDictionary.
	self assert: awareness asUpdate equals: #[ 1 172 2 1 15 123 34 110 97 109 101 34 58 34 90 111 195 169 34 125 ]
]

{ #category : 'tests' }
YAwarenessTest >> testNobodyElseSaysThatIAmGone [

	| one two |
	one := self awarenessOf: 1.
	two := self awarenessOf: 2.
	one localStateAt: 'x' put: 1.
	two applyUpdate: one asUpdate.
	two removeAll: #( 1 ) origin: nil.
	self assert: (two stateOf: 1) isNil.
	one applyUpdate: (two updateFor: #( 1 )).
	self assert: ((one stateOf: 1) at: 'x') equals: 1.
	two applyUpdate: one asUpdate.
	self assert: ((two stateOf: 1) at: 'x') equals: 1
]

{ #category : 'tests' }
YAwarenessTest >> testOldStateIsIgnored [

	| one two old |
	one := self awarenessOf: 1.
	two := self awarenessOf: 2.
	one localStateAt: 'x' put: 1.
	old := one asUpdate.
	one localStateAt: 'x' put: 2.
	two applyUpdate: one asUpdate.
	two applyUpdate: old.
	self assert: ((two stateOf: 1) at: 'x') equals: 2
]

{ #category : 'tests' }
YAwarenessTest >> testRefreshTellsMyStateAgain [

	| awareness updates |
	awareness := self awarenessOf: 1.
	updates := OrderedCollection new.
	awareness whenUpdatedDo: [ :event | updates add: event updated ].
	time := 14999.
	awareness refresh.
	self assertEmpty: updates.
	time := 15000.
	awareness refresh.
	self assert: updates asArray equals: #( #( 1 ) )
]

{ #category : 'tests' }
YAwarenessTest >> testStateThatComesBackIsNoNews [
	"The clients of y-websocket send back what they get. An old state is not even read, so a wrong one harms nobody."

	| one two told |
	one := self awarenessOf: 1.
	two := self awarenessOf: 2.
	one localStateAt: 'x' put: 1.
	two applyUpdate: one asUpdate.
	told := 0.
	two whenUpdatedDo: [ :event | told := told + 1 ].
	two applyUpdate: one asUpdate.
	two applyUpdate: #[ 1 1 1 1 123 ].
	self assert: told equals: 0.
	self assert: two clients size equals: 2.
	two applyUpdate: #[ 1 1 1 6 32 110 117 108 108 32 ].
	self assert: told equals: 1.
	self assert: (two stateOf: 1) isNil
]

{ #category : 'tests' }
YAwarenessTest >> testTimeout [

	| one two gone |
	one := self awarenessOf: 1.
	two := self awarenessOf: 2.
	one localStateAt: 'x' put: 1.
	two applyUpdate: one asUpdate.
	two whenChangedDo: [ :event | gone := event removed ].
	time := 29999.
	two refresh.
	self assert: gone isNil.
	time := 30000.
	two refresh.
	self assert: gone equals: #( 1 ).
	self assert: two clients equals: #( 2 ).
	self assert: (two clockOf: 1) equals: 1.
	time := 400000.
	two refresh.
	self assert: (two clockOf: 1) isNil
]

{ #category : 'tests' }
YAwarenessTest >> testTooManyClients [

	| awareness |
	awareness := self awarenessOf: 1.
	awareness maximumStates: 2.
	awareness applyUpdate: #[ 1 5 1 2 123 125 ].
	self should: [ awareness applyUpdate: #[ 1 6 1 2 123 125 ] ] raise: YLimitError
]

{ #category : 'tests' }
YAwarenessTest >> testWhoComesBackIsAdded [

	| one two added |
	one := self awarenessOf: 1.
	two := self awarenessOf: 2.
	one localStateAt: 'x' put: 1.
	two applyUpdate: one asUpdate.
	two applyUpdate: (one updateWithout: #( 1 )).
	self assert: two clients equals: #( 2 ).
	two whenChangedDo: [ :event | added := event added ].
	one localStateAt: 'x' put: 1.
	two applyUpdate: one asUpdate.
	self assert: added equals: #( 1 )
]
