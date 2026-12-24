"
I write a value as `String(value)` does in JavaScript. That is what Yjs puts into the text of an XML document for an attribute that is no string: a list becomes its elements with commas between them, and any other object `[object Object]`.

String streamContents: [ :stream | YPlainWriter new write: #( 1 'a' nil ) on: stream ] ""'1,a,'""
"
Class {
	#name : 'YPlainWriter',
	#superclass : 'YJsonWriter',
	#category : 'Yjs-Core-Values',
	#package : 'Yjs-Core',
	#tag : 'Values'
}

{ #category : 'visiting' }
YPlainWriter >> visitArray: anArray [

	anArray
		do: [ :each | (each isNil or: [ each == YUndefined default ]) ifFalse: [ each acceptYjsVisitor: self ] ]
		separatedBy: [ stream nextPut: $, ]
]

{ #category : 'visiting' }
YPlainWriter >> visitBigInt: anInteger [

	anInteger printOn: stream
]

{ #category : 'visiting' }
YPlainWriter >> visitBytes: aByteArray [

	self visitArray: aByteArray
]

{ #category : 'visiting' }
YPlainWriter >> visitDictionary: aDictionary [

	stream nextPutAll: '[object Object]'
]

{ #category : 'visiting' }
YPlainWriter >> visitFloat: aFloat [

	aFloat isNaN ifTrue: [ ^ stream nextPutAll: 'NaN' ].
	aFloat isFinite ifTrue: [ ^ super visitFloat: aFloat ].
	aFloat < 0 ifTrue: [ stream nextPut: $- ].
	stream nextPutAll: 'Infinity'
]

{ #category : 'visiting' }
YPlainWriter >> visitOther: anObject [
	"A shared type or a document."

	anObject printPlainOn: stream
]

{ #category : 'visiting' }
YPlainWriter >> visitString: aString [

	stream nextPutAll: aString
]

{ #category : 'visiting' }
YPlainWriter >> visitUndefined: anObject [

	stream nextPutAll: 'undefined'
]
