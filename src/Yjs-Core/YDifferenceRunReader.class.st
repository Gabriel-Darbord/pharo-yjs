"
I read what YDifferenceRunWriter writes. The numbers I answer are clocks, so I refuse a negative one.
"
Class {
	#name : 'YDifferenceRunReader',
	#superclass : 'YRunReader',
	#instVars : [
		'difference'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'initialization' }
YDifferenceRunReader >> initialize [

	super initialize.
	difference := 0
]

{ #category : 'reading' }
YDifferenceRunReader >> next [

	count = 0 ifTrue: [ self readRun ].
	count := count - 1.
	value := value + difference.
	(value between: 0 and: YValue maximumSafeInteger) ifFalse: [ YDecodeError signal: 'A clock is out of range' ].
	^ value
]

{ #category : 'private' }
YDifferenceRunReader >> readRun [

	| coded |
	coded := reader readInt.
	difference := coded bitShift: -1.
	count := coded odd
		         ifTrue: [ reader readUint + 2 ]
		         ifFalse: [ 1 ]
]
