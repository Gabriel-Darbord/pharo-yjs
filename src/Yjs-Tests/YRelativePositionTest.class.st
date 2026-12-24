"
I follow `relativePositions.tests.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns), and add positions between emoji.
"
Class {
	#name : 'YRelativePositionTest',
	#superclass : 'YTestCase',
	#instVars : [
		'document',
		'text'
	],
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'asserting' }
YRelativePositionTest >> assertPositionsAfter: aCollection [
	"Insert each text at the beginning, then name each place, go through bytes and JSON, and find it again."

	aCollection do: [ :each | text insert: each at: 1 ].
	1 to: text size do: [ :index |
			-1 to: 1 do: [ :assoc |
					| position |
					position := YRelativePosition in: text at: index assoc: assoc.
					{
						position.
						(YRelativePosition fromBytes: position asBytes).
						(YRelativePosition fromJsonValue: position asJsonValue) } do: [ :each |
							| found |
							found := each positionIn: document.
							self assert: found type identicalTo: text.
							self assert: found index equals: index.
							self assert: found assoc equals: assoc ] ] ]
]

{ #category : 'running' }
YRelativePositionTest >> setUp [

	super setUp.
	document := YDocument new.
	text := document getText: 'text'
]

{ #category : 'tests' }
YRelativePositionTest >> testBadBytes [

	self should: [ YRelativePosition fromBytes: #[ 9 9 9 ] ] raise: YError.
	self should: [ YRelativePosition fromBytes: #[  ] ] raise: YError
]

{ #category : 'tests' }
YRelativePositionTest >> testEmojiBefore [
	"The two units of an emoji are one character, and somebody who inserts one moves the cursor by one."

	| position found |
	text add: 'hello'.
	position := YRelativePosition in: text at: 3.
	text insert: (String with: (Character value: 16r1F600)) at: 1.
	found := position positionIn: document.
	self assert: found index equals: 4.
	self assert: found unitIndex equals: 4.
	self assert: (text at: found index) equals: $l
]

{ #category : 'tests' }
YRelativePositionTest >> testEmptyText [

	| position |
	self assertPositionsAfter: #(  ).
	position := (YRelativePosition in: text at: 1) positionIn: document.
	self assert: position index equals: 1
]

{ #category : 'tests' }
YRelativePositionTest >> testFollowingWithoutUndo [

	| position |
	text add: 'abcde'.
	position := YRelativePosition in: text at: 3.
	self assert: (position positionIn: document followingRedone: true) index equals: 3.
	self assert: (position positionIn: document followingRedone: false) index equals: 3
]

{ #category : 'tests' }
YRelativePositionTest >> testInADocumentThatLacksTheElement [

	| position |
	text add: 'hello'.
	position := YRelativePosition in: text at: 3.
	self assert: (position positionIn: YDocument new) isNil
]

{ #category : 'tests' }
YRelativePositionTest >> testOneCharacter [

	self assertPositionsAfter: #( '1' )
]

{ #category : 'tests' }
YRelativePositionTest >> testOneItem [

	self assertPositionsAfter: #( 'abc' )
]

{ #category : 'tests' }
YRelativePositionTest >> testOneItemAmongOthers [

	self assertPositionsAfter: #( '1' 'abc' 'z' 'y' 'x' )
]

{ #category : 'tests' }
YRelativePositionTest >> testSideOfInsertion [

	| right left |
	text add: '12'.
	right := YRelativePosition in: text at: 2 assoc: 0.
	left := YRelativePosition in: text at: 2 assoc: -1.
	text insert: 'x' at: 2.
	self assert: (right positionIn: document) index equals: 3.
	self assert: (left positionIn: document) index equals: 2
]

{ #category : 'tests' }
YRelativePositionTest >> testThreeItems [

	self assertPositionsAfter: #( 'abc' '1' 'xyz' )
]

{ #category : 'tests' }
YRelativePositionTest >> testTwoCharacters [

	self assertPositionsAfter: #( '2' '1' )
]

{ #category : 'tests' }
YRelativePositionTest >> testWithUndo [

	| position manager copy |
	text add: 'hello world'.
	position := YRelativePosition in: text at: 2.
	manager := YUndoManager on: text.
	text removeFrom: 1 to: 6.
	self assert: (position positionIn: document) index equals: 1.
	manager undo.
	self assert: (position positionIn: document) index equals: 2.
	self assert: (position positionIn: document followingRedone: false) index equals: 7.
	copy := YDocument fromUpdate: document asUpdate.
	self assert: (position positionIn: copy) index equals: 7
]
