"
I hold all the structs of one client, in the order of their clocks and without a gap, and find the one with a given clock.
"
Class {
	#name : 'YStructList',
	#superclass : 'Object',
	#instVars : [
		'structs',
		'size'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'adding' }
YStructList >> add: aStruct [

	(size > 0 and: [ self last endClock ~= aStruct clock ]) ifTrue: [ YError signal: 'A struct does not follow the one before it' ].
	self makeRoom.
	size := size + 1.
	structs at: size put: aStruct.
	^ aStruct
]

{ #category : 'accessing' }
YStructList >> at: anInteger [

	^ structs at: anInteger
]

{ #category : 'accessing' }
YStructList >> at: anInteger put: aStruct [

	^ structs at: anInteger put: aStruct
]

{ #category : 'garbage' }
YStructList >> collectFrom: start to: end in: aDocument [
	"Forget the content of the deleted items that begin before the clock end."

	| index struct |
	index := self indexOf: start.
	[ index <= size and: [ (struct := structs at: index) clock < end ] ] whileTrue: [
			(struct isItem and: [ struct isDeleted and: [ struct isKept not and: [ aDocument collects: struct ] ] ]) ifTrue: [
				struct collectIn: aDocument store ].
			index := index + 1 ]
]

{ #category : 'deleting' }
YStructList >> deleteFrom: start to: end in: aTransaction [
	"Delete my elements from the clock start up to the one before end."

	| index struct |
	index := self indexOf: start.
	struct := structs at: index.
	(struct isDeleted not and: [ struct clock < start ]) ifTrue: [
			self insert: (struct splitAt: start - struct clock in: aTransaction) at: index + 1.
			index := index + 1 ].
	[ index <= size and: [ (struct := structs at: index) clock < end ] ] whileTrue: [
			struct isDeleted ifFalse: [
					end < struct endClock ifTrue: [ self insert: (struct splitAt: end - struct clock in: aTransaction) at: index + 1 ].
					struct deleteIn: aTransaction ].
			index := index + 1 ]
]

{ #category : 'enumerating' }
YStructList >> do: aBlock [

	1 to: size do: [ :index | aBlock value: (structs at: index) ]
]

{ #category : 'accessing' }
YStructList >> endClock [
	"Answer the clock that the next struct must have."

	^ size = 0
		  ifTrue: [ 0 ]
		  ifFalse: [ self last endClock ]
]

{ #category : 'accessing' }
YStructList >> first [

	^ structs at: 1
]

{ #category : 'accessing' }
YStructList >> indexOf: aClock [
	"Answer the index of the struct that holds the element with aClock. The first guess is where it would be if all the structs had the same length."

	| low high middle struct |
	low := 1.
	high := size.
	struct := structs at: high.
	struct clock = aClock ifTrue: [ ^ high ].
	(aClock < 0 or: [ aClock >= struct endClock ]) ifTrue: [
		YError signal: 'There is no element with this clock: ' , aClock printString ].
	middle := aClock * (high - 1) // (struct endClock - 1 max: 1) + 1.
	[ low <= high ] whileTrue: [
			struct := structs at: middle.
			struct clock <= aClock
				ifTrue: [
						aClock < struct endClock ifTrue: [ ^ middle ].
						low := middle + 1 ]
				ifFalse: [ high := middle - 1 ].
			middle := low + high // 2 ].
	YError signal: 'There is no element with this clock: ' , aClock printString
]

{ #category : 'splitting' }
YStructList >> indexOfStart: aClock in: aTransaction [
	"Answer the index of the struct that begins with the element with aClock. An item that begins before it is cut there. Garbage is not cut."

	| index struct |
	index := self indexOf: aClock.
	struct := structs at: index.
	(struct clock < aClock and: [ struct isItem ]) ifFalse: [ ^ index ].
	self insert: (struct splitAt: aClock - struct clock in: aTransaction) at: index + 1.
	^ index + 1
]

{ #category : 'initialization' }
YStructList >> initialize [

	super initialize.
	structs := Array new: 4.
	size := 0
]

{ #category : 'adding' }
YStructList >> insert: aStruct at: anInteger [

	self makeRoom.
	self moveFrom: anInteger.
	structs at: anInteger put: aStruct.
	size := size + 1
]

{ #category : 'joining' }
YStructList >> joinFrom: start to: end [
	"Join the structs between two clocks, and the one behind them, as far as they belong together."

	| index |
	index := size min: 1 + (self indexOf: end - 1).
	[ index > 1 and: [ (structs at: index) clock >= start ] ] whileTrue: [ index := index - 1 - (self joinLeftOf: index) ]
]

{ #category : 'joining' }
YStructList >> joinFromIndex: start to: end [

	| index |
	index := end.
	[ index >= start ] whileTrue: [ index := index - 1 - (self joinLeftOf: index) ]
]

{ #category : 'joining' }
YStructList >> joinLeftOf: anInteger [
	"Join the struct at anInteger with the ones before it as far as they belong together. Answer how many have gone. The first one takes over the others in their order: each step then adds a little to its end, and does not copy all that came before."

	| first |
	first := anInteger.
	[ first > 1 and: [ (structs at: first - 1) canTakeOver: (structs at: first) ] ] whileTrue: [ first := first - 1 ].
	first = anInteger ifTrue: [ ^ 0 ].
	first + 1 to: anInteger do: [ :index | (structs at: first) takeOver: (structs at: index) ].
	self removeFrom: first + 1 to: anInteger.
	^ anInteger - first
]

{ #category : 'accessing' }
YStructList >> last [

	^ structs at: size
]

{ #category : 'private' }
YStructList >> makeRoom [

	| larger |
	size < structs size ifTrue: [ ^ self ].
	larger := Array new: size * 2.
	larger
		replaceFrom: 1
		to: size
		with: structs
		startingAt: 1.
	structs := larger
]

{ #category : 'private' }
YStructList >> moveFrom: anInteger [
	"Move all the structs from there on one place to the right. replaceFrom:to:with:startingAt: goes wrong when it does so in one Array, so they go through a small one, the last ones first. A copy of all of them would be a large object for each struct that comes in."

	| block end start |
	block := Array new: (size - anInteger + 1 min: 500).
	end := size.
	[ end >= anInteger ] whileTrue: [
			start := end - block size + 1 max: anInteger.
			block
				replaceFrom: 1
				to: end - start + 1
				with: structs
				startingAt: start.
			structs
				replaceFrom: start + 1
				to: end + 1
				with: block
				startingAt: 1.
			end := start - 1 ]
]

{ #category : 'removing' }
YStructList >> removeFrom: start to: end [

	structs
		replaceFrom: start
		to: size - (end - start + 1)
		with: structs
		startingAt: end + 1.
	size - (end - start) to: size do: [ :index | structs at: index put: nil ].
	size := size - (end - start + 1)
]

{ #category : 'accessing' }
YStructList >> size [

	^ size
]

{ #category : 'accessing' }
YStructList >> structAt: aClock [
	"Answer the struct that holds the element with aClock."

	^ structs at: (self indexOf: aClock)
]

{ #category : 'splitting' }
YStructList >> structEndingAt: aClock in: aTransaction [
	"Answer the struct whose last element has aClock. An item that goes on behind it is cut there."

	| index struct |
	index := self indexOf: aClock.
	struct := structs at: index.
	(aClock ~= (struct endClock - 1) and: [ struct isItem ]) ifTrue: [
		self insert: (struct splitAt: aClock - struct clock + 1 in: aTransaction) at: index + 1 ].
	^ struct
]

{ #category : 'accessing' }
YStructList >> structStartingAt: aClock in: aTransaction [

	| index |
	index := self indexOfStart: aClock in: aTransaction.
	^ structs at: index
]

{ #category : 'splitting' }
YStructList >> structsFrom: start length: length in: aTransaction do: aBlock [
	"Evaluate aBlock with the structs of the elements from the clock start on. The first and the last one are cut to fit."

	| end index struct |
	length = 0 ifTrue: [ ^ self ].
	end := start + length.
	index := self indexOfStart: start in: aTransaction.
	[
		struct := structs at: index.
		index := index + 1.
		end < struct endClock ifTrue: [ self indexOfStart: end in: aTransaction ].
		aBlock value: struct.
		index <= size and: [ (structs at: index) clock < end ] ] whileTrue
]

{ #category : 'enumerating' }
YStructList >> structsFrom: start to: end do: aBlock [
	"Evaluate aBlock with the structs that hold the elements from the clock start up to the one before end, as far as they are here. None is cut."

	| index |
	start < self endClock ifFalse: [ ^ self ].
	index := self indexOf: start.
	[ index <= size and: [ (structs at: index) clock < end ] ] whileTrue: [
			aBlock value: (structs at: index).
			index := index + 1 ]
]

{ #category : 'writing' }
YStructList >> writeOn: anEncoder client: aClient since: aClock [
	"Write the elements from aClock on. The first struct may be written in part."

	| start index |
	start := aClock max: self first clock.
	index := self indexOf: start.
	anEncoder
		writeUint: size - index + 1;
		writeClient: aClient;
		writeUint: start.
	(structs at: index) writeOn: anEncoder from: start - (structs at: index) clock.
	index + 1 to: size do: [ :each | (structs at: each) writeOn: anEncoder from: 0 ]
]

{ #category : 'writing' }
YStructList >> writeOn: anEncoder client: aClient upTo: aClock [
	"Write the structs before aClock. There must be one that begins there, unless it is my end."

	| last |
	last := self indexOf: aClock - 1.
	anEncoder
		writeUint: last;
		writeClient: aClient;
		writeUint: 0.
	1 to: last do: [ :index | (structs at: index) writeOn: anEncoder from: 0 ]
]
