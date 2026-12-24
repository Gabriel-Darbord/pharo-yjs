"
I am a BigInt of JavaScript that is small enough to be mistaken for an ordinary number.

JavaScript has two kinds of whole numbers. An ordinary one is exact up to 2^53, a BigInt is written with an `n`, as in `5n`. A Pharo integer beyond 2^53 is always written as a BigInt, and a BigInt beyond 2^53 is read as a plain integer. A smaller BigInt is read as an instance of me, so that it is written as a BigInt again.

```smalltalk
(YBigInt value: 5) value. ""5""
```
"
Class {
	#name : 'YBigInt',
	#superclass : 'Object',
	#instVars : [
		'value'
	],
	#category : 'Yjs-Core-Values',
	#package : 'Yjs-Core',
	#tag : 'Values'
}

{ #category : 'instance creation' }
YBigInt class >> value: anInteger [

	^ self new setValue: anInteger
]

{ #category : 'comparing' }
YBigInt >> = anObject [

	^ self class = anObject class and: [ value = anObject value ]
]

{ #category : 'visiting' }
YBigInt >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitBigInt: value
]

{ #category : 'converting' }
YBigInt >> asInteger [

	^ value
]

{ #category : 'comparing' }
YBigInt >> hash [

	^ value hash
]

{ #category : 'printing' }
YBigInt >> printOn: aStream [

	aStream
		print: value;
		nextPut: $n
]

{ #category : 'initialization' }
YBigInt >> setValue: anInteger [

	value := anInteger
]

{ #category : 'evaluating' }
YBigInt >> value [

	^ value
]
