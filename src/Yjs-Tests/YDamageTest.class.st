"
I damage updates at random and read them. Each must give an error or a document that still works, in a limited time.
"
Class {
	#name : 'YDamageTest',
	#superclass : 'YTestCase',
	#category : 'Yjs-Tests-Whole library',
	#package : 'Yjs-Tests',
	#tag : 'Whole library'
}

{ #category : 'tests' }
YDamageTest >> testBadUpdateChangesNothing [

	| document before |
	document := YDamage new documentOfText.
	before := document asUpdate.
	self should: [ document applyUpdate: before allButLast ] raise: YError.
	self should: [ document applyUpdate: #[ 1 2 3 4 5 ] ] raise: YError.
	self assert: document asUpdate equals: before
]

{ #category : 'tests' }
YDamageTest >> testDeepJson [

	| json |
	json := (String new: 100000 withAll: $[) , (String new: 100000 withAll: $]).
	self should: [ YJsonReader valueFrom: json ] raise: YLimitError
]

{ #category : 'tests' }
YDamageTest >> testDeepTypes [
	"Lists in lists that are shared types. They can be stored, read and removed."

	| document bytes copy |
	document := YDocument new.
	document transact: [
			| list |
			list := document getArray: 'list'.
			5000 timesRepeat: [ list := list add: YArray new ] ].
	bytes := document asUpdate.
	copy := YDocument fromUpdate: bytes.
	self assert: (copy getArray: 'list') asPlainValue size equals: 1.
	(copy getArray: 'list') removeAt: 1.
	self assertEmpty: (copy getArray: 'list')
]

{ #category : 'tests' }
YDamageTest >> testDeepValue [
	"Lists in lists, each of two bytes."

	| bytes |
	bytes := ByteArray streamContents: [ :stream |
			         stream nextPutAll: #[ 1 1 1 0 8 1 1 97 1 ].
			         100000 timesRepeat: [ stream nextPutAll: #[ 117 1 ] ].
			         stream nextPutAll: #[ 126 0 ] ].
	self should: [ YDocument new applyUpdate: bytes ] raise: YLimitError
]

{ #category : 'tests' }
YDamageTest >> testEveryCut [
	"An update that ends too early is never taken for a whole one, wherever it ends."

	| document |
	document := YDamage new documentOfText.
	{
		(document asUpdate -> #applyUpdate:).
		(document asUpdateV2 -> #applyUpdateV2:) } do: [ :each |
			0 to: each key size - 1 do: [ :size |
					| copy |
					copy := YDocument new.
					self should: [ copy perform: each value with: (each key first: size) ] raise: YError.
					self assertEmpty: copy stateVector ] ]
]

{ #category : 'tests' }
YDamageTest >> testHugeCounts [
	"A few bytes cannot make the library reserve much memory."

	| huge |
	huge := #[ 255 255 255 255 255 255 15 ].
	{
		huge.
		(#[ 1 ] , huge).
		(#[ 1 1 1 0 4 1 1 97 ] , huge).
		(#[ 1 1 1 0 8 1 1 97 ] , huge).
		(#[ 1 1 1 0 8 1 1 97 1 117 ] , huge).
		(#[ 1 1 1 0 8 1 1 97 1 118 ] , huge).
		(#[ 1 1 1 0 3 1 1 97 ] , huge).
		(#[ 0 ] , huge).
		(#[ 0 1 1 ] , huge) } do: [ :bytes |
			self should: [ YDocument new applyUpdate: bytes ] raise: YError.
			self
				should: [
						YUpdate merge: {
								bytes.
								#[ 0 0 ] } ]
				raise: YError ].
	{
		huge.
		(#[ 0 ] , huge).
		(#[ 0 0 ] , huge).
		(#[ 0 0 0 0 0 0 0 0 0 ] , huge) } do: [ :bytes | self should: [ YDocument new applyUpdateV2: bytes ] raise: YError ]
]

{ #category : 'tests' }
YDamageTest >> testRandomDamage [
	"A short run. `(YDamage seed: 1) run: 100000` is the long one."

	| counts |
	counts := (YDamage seed: 42) run: 3000.
	self assert: (counts at: #document) + (counts at: #error) equals: 3000.
	self assert: (counts at: #document) > 0
]
