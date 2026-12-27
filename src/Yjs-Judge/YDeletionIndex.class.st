"
I am the other way to find who deleted an element: the deletions of all labels in one sorted list for each client, cut into segments that have the same labels throughout. A YPermanentUserData looks into the set of each label instead. YAuthorsMeasure compares the two, and I am here only for that.

```smalltalk
| document people |
document := YDocument new.
people := YPermanentUserData on: document.
people mapTo: 'user a'.
(document getText: 'text') add: 'Hello'; removeAt: 1.
((YDeletionIndex on: people) labelsOfDeleted: (YId client: document clientId clock: 2)) size
```

"
Class {
	#name : 'YDeletionIndex',
	#superclass : 'Object',
	#instVars : [
		'segments'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YDeletionIndex class >> on: aPermanentUserData [

	^ self new setPeople: aPermanentUserData
]

{ #category : 'asking' }
YDeletionIndex >> labelsOfDeleted: anId [

	| list low high |
	list := segments at: anId client ifAbsent: [ ^ #(  ) ].
	low := 1.
	high := list size.
	[ low <= high ] whileTrue: [
			| middle segment |
			middle := low + high // 2.
			segment := list at: middle.
			segment first <= anId clock
				ifTrue: [
						anId clock < segment second ifTrue: [ ^ segment third ].
						low := middle + 1 ]
				ifFalse: [ high := middle - 1 ] ].
	^ #(  )
]

{ #category : 'private' }
YDeletionIndex >> segmentsOf: aCollection [
	"Answer an array for each segment: its first clock, the clock behind it, and the labels. Walk through the places where a deletion begins or ends, with the labels that hold there."

	| edges active |
	edges := OrderedCollection new: aCollection size * 2.
	aCollection do: [ :each |
			edges
				add: {
						each value clock.
						true.
						each key };
				add: {
						each value endClock.
						false.
						each key } ].
	edges sort: [ :a :b | a first <= b first ].
	active := #(  ).
	^ Array streamContents: [ :stream |
			  edges overlappingPairsDo: [ :edge :next |
					  active := edge second
						            ifTrue: [ active copyWith: edge third ]
						            ifFalse: [ active copyWithout: edge third ].
					  (active isEmpty or: [ edge first = next first ]) ifFalse: [
							  stream nextPut: {
									  edge first.
									  next first.
									  active } ] ] ]
]

{ #category : 'initialization' }
YDeletionIndex >> setPeople: aPermanentUserData [

	| found |
	found := Dictionary new.
	aPermanentUserData labels do: [ :label |
			(aPermanentUserData deletionsOf: label) clientsAndRangesDo: [ :client :ranges |
					| list |
					list := found at: client ifAbsentPut: [ OrderedCollection new ].
					ranges do: [ :range | list add: label -> range ] ] ].
	segments := found collect: [ :each | self segmentsOf: each ]
]
