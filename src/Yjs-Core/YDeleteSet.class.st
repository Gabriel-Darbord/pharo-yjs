"
I am a set of deleted elements: for each client a list of YDeleteRanges.

A deletion has no clock of its own. That is why an update holds me as a whole, and applying me twice does no harm.
"
Class {
	#name : 'YDeleteSet',
	#superclass : 'Object',
	#instVars : [
		'ranges'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'instance creation' }
YDeleteSet class >> fromBytes: aByteArray [
	"Read a set that stands alone, as in the records of a YPermanentUserData. Yjs always writes it in version 1 of the format."

	^ (self readFrom: (YUpdateDecoderV1 on: aByteArray)) compact
]

{ #category : 'instance creation' }
YDeleteSet class >> merge: aCollection [
	"Answer a set of what the delete sets in aCollection hold together."

	| merged |
	merged := self new.
	aCollection do: [ :each | merged addAll: each ].
	^ merged compact
]

{ #category : 'instance creation' }
YDeleteSet class >> readFrom: aDecoder [
	"Yjs writes no range without a length. Somebody else might, and it deletes nothing."

	| set |
	set := self new.
	aDecoder readUint timesRepeat: [
			| client |
			aDecoder resetDeleteClock.
			client := aDecoder readUint.
			aDecoder readUint timesRepeat: [
					| clock length |
					clock := aDecoder readDeleteClock.
					length := aDecoder readDeleteLength.
					clock + length > YValue maximumSafeInteger ifTrue: [ YDecodeError signal: 'A deletion is out of range' ].
					length > 0 ifTrue: [ set addClient: client clock: clock length: length ] ] ].
	^ set
]

{ #category : 'comparing' }
YDeleteSet >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	(self class = anObject class and: [ ranges size = anObject clients size ]) ifFalse: [ ^ false ].
	ranges keysAndValuesDo: [ :client :list | list = (anObject rangesOf: client) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'adding' }
YDeleteSet >> addAll: aDeleteSet [

	aDeleteSet clientsAndRangesDo: [ :client :others | (self rangesOrNewOf: client) addAllLast: others ]
]

{ #category : 'adding' }
YDeleteSet >> addClient: aClient clock: aClock length: aLength [

	(self rangesOrNewOf: aClient) addLast: (YDeleteRange clock: aClock length: aLength)
]

{ #category : 'converting' }
YDeleteSet >> asBytes [

	^ YUpdateEncoderV1 streamContents: [ :encoder | self writeOn: encoder ]
]

{ #category : 'accessing' }
YDeleteSet >> clients [

	^ ranges keys
]

{ #category : 'enumerating' }
YDeleteSet >> clientsAndRangesDo: aBlock [

	ranges keysAndValuesDo: aBlock
]

{ #category : 'compacting' }
YDeleteSet >> compact [
	"Sort the ranges of each client and join those that touch or overlap."

	ranges keysAndValuesDo: [ :client :list | list size > 1 ifTrue: [ self compactRanges: list ] ]
]

{ #category : 'private' }
YDeleteSet >> compactRanges: list [

	| last |
	list sort: [ :a :b | a clock <= b clock ].
	last := 1.
	2 to: list size do: [ :index |
			| left right |
			left := list at: last.
			right := list at: index.
			left endClock >= right clock
				ifTrue: [ list at: last put: (left joinedWith: right) ]
				ifFalse: [
						last := last + 1.
						list at: last put: right ] ].
	list removeLast: list size - last
]

{ #category : 'comparing' }
YDeleteSet >> hash [

	^ ranges inject: ranges size hash into: [ :hash :list | hash bitXor: list hash ]
]

{ #category : 'testing' }
YDeleteSet >> includesClient: aClient clock: aClock [
	"Answer whether the element is deleted. I must be compact."

	| list low high |
	list := ranges at: aClient ifAbsent: [ ^ false ].
	low := 1.
	high := list size.
	[ low <= high ] whileTrue: [
			| middle range |
			middle := low + high // 2.
			range := list at: middle.
			range clock <= aClock
				ifTrue: [
						aClock < range endClock ifTrue: [ ^ true ].
						low := middle + 1 ]
				ifFalse: [ high := middle - 1 ] ].
	^ false
]

{ #category : 'testing' }
YDeleteSet >> includesStruct: aStruct [
	"Answer whether the first element of aStruct is deleted."

	^ self includesClient: aStruct client clock: aStruct clock
]

{ #category : 'initialization' }
YDeleteSet >> initialize [

	super initialize.
	ranges := OrderedDictionary new
]

{ #category : 'testing' }
YDeleteSet >> isEmpty [

	^ ranges isEmpty
]

{ #category : 'copying' }
YDeleteSet >> postCopy [

	super postCopy.
	ranges := ranges collect: [ :each | each copy ]
]

{ #category : 'printing' }
YDeleteSet >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	ranges associations
		do: [ :each |
				aStream
					print: each key;
					nextPutAll: ': '.
				each value do: [ :range | aStream print: range ] separatedBy: [ aStream space ] ]
		separatedBy: [ aStream nextPutAll: ', ' ].
	aStream nextPut: $)
]

{ #category : 'accessing' }
YDeleteSet >> rangesOf: aClient [

	^ ranges at: aClient ifAbsent: [ #(  ) ]
]

{ #category : 'enumerating' }
YDeleteSet >> rangesOf: aClient from: aClock to: endClock do: aBlock [
	"Evaluate aBlock with each part of my ranges that is between aClock and endClock, which does not belong to it. I must be compact."

	| list low high |
	list := ranges at: aClient ifAbsent: [ ^ self ].
	low := 1.
	high := list size + 1.
	[ low < high ] whileTrue: [
			| middle |
			middle := low + high // 2.
			(list at: middle) endClock <= aClock
				ifTrue: [ low := middle + 1 ]
				ifFalse: [ high := middle ] ].
	[ low <= list size and: [ (list at: low) clock < endClock ] ] whileTrue: [
			| range start |
			range := list at: low.
			start := range clock max: aClock.
			aBlock value: (YDeleteRange clock: start length: (range endClock min: endClock) - start).
			low := low + 1 ]
]

{ #category : 'private' }
YDeleteSet >> rangesOrNewOf: aClient [

	^ ranges at: aClient ifAbsentPut: [ OrderedCollection new: 4 ]
]

{ #category : 'writing' }
YDeleteSet >> writeOn: anEncoder [
	"Write the clients from the highest to the lowest."

	anEncoder writeUint: ranges size.
	(ranges keys asArray sort: [ :a :b | a > b ]) do: [ :client |
			| list |
			list := ranges at: client.
			anEncoder
				resetDeleteClock;
				writeUint: client;
				writeUint: list size.
			list do: [ :range | anEncoder writeDeleteClock: range clock length: range length ] ]
]
