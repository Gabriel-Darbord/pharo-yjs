"
I merge the structs of several updates into one list, without a document. The updates may overlap, and what is missing between them becomes a YSkip.

`cursors` are streams on the structs of the updates, `structs` is the result, and `current` the struct that is not finished, because a later one may lengthen it.

The result is the one of Yjs, byte for byte.

Reference: `mergeUpdatesV2` in `updates.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUpdateMerger',
	#superclass : 'Object',
	#instVars : [
		'cursors',
		'structs',
		'current'
	],
	#category : 'Yjs-Core-Document',
	#package : 'Yjs-Core',
	#tag : 'Document'
}

{ #category : 'instance creation' }
YUpdateMerger class >> on: aCollection [
	"Answer an instance that merges the lists of structs in aCollection."

	^ self new setLists: aCollection
]

{ #category : 'merging' }
YUpdateMerger >> continueWith: aCursor [
	"The next struct belongs to the client of the current one. It may leave a gap, or overlap."

	| struct known |
	struct := aCursor peek.
	known := current endClock - struct clock.
	known < 0 ifTrue: [
			^ current isSkip
				  ifTrue: [ current length: struct endClock - current clock ]
				  ifFalse: [ self startWith: (YSkip client: struct client clock: current endClock length: known negated) ] ].
	known > 0 ifTrue: [
			current isSkip
				ifTrue: [ current length: current length - known ]
				ifFalse: [ struct := struct withoutFirst: known ] ].
	(current absorb: struct) ifTrue: [ ^ self ].
	self startWith: struct.
	aCursor next
]

{ #category : 'sorting' }
YUpdateMerger >> is: aCursor before: anotherCursor [

	| struct other |
	struct := aCursor peek.
	other := anotherCursor peek.
	struct client = other client ifFalse: [ ^ struct client > other client ].
	^ struct clock < other clock or: [ struct clock = other clock and: [ struct class ~~ other class ] ]
]

{ #category : 'merging' }
YUpdateMerger >> isNext: aStruct of: aClient [

	^ aStruct isNotNil and: [ aStruct client = aClient and: [ aStruct clock = current endClock ] ]
]

{ #category : 'merging' }
YUpdateMerger >> merge [

	[
		cursors := cursors reject: [ :each | each atEnd ].
		cursors isEmpty ] whileFalse: [
			self sortCursors.
			self takeFrom: cursors first ].
	current ifNotNil: [ structs add: current ]
]

{ #category : 'initialization' }
YUpdateMerger >> setLists: aCollection [

	cursors := aCollection collect: [ :each | (each reject: [ :struct | struct isSkip ]) readStream ] as: OrderedCollection
]

{ #category : 'merging' }
YUpdateMerger >> skipKnownIn: aCursor [
	"Pass over what the result has already. Answer false when another cursor may come first after that."

	| client struct hasSkipped |
	struct := aCursor peek.
	client := struct client.
	hasSkipped := false.
	[ struct isNotNil and: [ struct endClock <= current endClock and: [ struct client >= current client ] ] ] whileTrue: [
			aCursor next.
			struct := aCursor peek.
			hasSkipped := true ].
	^ struct isNotNil and: [ struct client = client and: [ hasSkipped not or: [ struct clock <= current endClock ] ] ]
]

{ #category : 'sorting' }
YUpdateMerger >> sortCursors [
	"Put the cursor with the highest client first, and among those the one with the lowest clock. Garbage and an item can have the same clock, and then the order tells which of them is taken. JavaScript leaves it open what happens then. I do what the sort of V8 does with a short list, up to the one in Node 24, and not what later ones do: take the run at the beginning, and insert the others one by one."

	| run |
	run := self sortedRun.
	run + 1 to: cursors size do: [ :index |
			| cursor low high |
			cursor := cursors at: index.
			low := 1.
			high := index.
			[ low < high ] whileTrue: [
					| middle |
					middle := low + high // 2.
					(self is: cursor before: (cursors at: middle))
						ifTrue: [ high := middle ]
						ifFalse: [ low := middle + 1 ] ].
			index - 1 to: low by: -1 do: [ :each | cursors at: each + 1 put: (cursors at: each) ].
			cursors at: low put: cursor ]
]

{ #category : 'sorting' }
YUpdateMerger >> sortedRun [
	"Answer how many cursors at the beginning are in order. If they are in the opposite order, turn them round."

	| size isDescending |
	cursors size < 2 ifTrue: [ ^ cursors size ].
	isDescending := self is: (cursors at: 2) before: cursors first.
	size := 2.
	[ size < cursors size and: [ (self is: (cursors at: size + 1) before: (cursors at: size)) = isDescending ] ] whileTrue: [
		size := size + 1 ].
	isDescending ifTrue: [ 1 to: size // 2 do: [ :index | cursors swap: index with: size + 1 - index ] ].
	^ size
]

{ #category : 'merging' }
YUpdateMerger >> startWith: aStruct [

	structs add: current.
	current := aStruct
]

{ #category : 'accessing' }
YUpdateMerger >> structs [

	structs ifNil: [
			structs := OrderedCollection new.
			self merge ].
	^ structs
]

{ #category : 'merging' }
YUpdateMerger >> takeFrom: aCursor [

	| client |
	client := aCursor peek client.
	current ifNil: [ current := aCursor next ] ifNotNil: [
			(self skipKnownIn: aCursor) ifFalse: [ ^ self ].
			current client = client
				ifTrue: [ self continueWith: aCursor ]
				ifFalse: [ self startWith: aCursor next ] ].
	[ self isNext: aCursor peek of: client ] whileTrue: [ self startWith: aCursor next ]
]
