"
I am a run of deleted elements of one client.
"
Class {
	#name : 'YDeleteRange',
	#superclass : 'Object',
	#instVars : [
		'clock',
		'length'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'instance creation' }
YDeleteRange class >> clock: aClock length: aLength [

	^ self basicNew setClock: aClock length: aLength
]

{ #category : 'comparing' }
YDeleteRange >> = anObject [

	^ self class = anObject class and: [ clock = anObject clock and: [ length = anObject length ] ]
]

{ #category : 'accessing' }
YDeleteRange >> clock [

	^ clock
]

{ #category : 'accessing' }
YDeleteRange >> endClock [
	"Answer the clock of the first element behind me."

	^ clock + length
]

{ #category : 'comparing' }
YDeleteRange >> hash [

	^ clock hash bitXor: length hash
]

{ #category : 'joining' }
YDeleteRange >> joinedWith: aRange [
	"Answer a range for both. aRange does not begin before me."

	^ self class clock: clock length: (length max: aRange endClock - clock)
]

{ #category : 'accessing' }
YDeleteRange >> length [

	^ length
]

{ #category : 'printing' }
YDeleteRange >> printOn: aStream [

	aStream
		print: clock;
		nextPut: $+;
		print: length
]

{ #category : 'initialization' }
YDeleteRange >> setClock: aClock length: aLength [

	clock := aClock.
	length := aLength
]
