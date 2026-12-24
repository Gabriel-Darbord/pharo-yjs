"
I am the value `undefined` of JavaScript. Pharo's nil stands for `null`, which is another value there, so a document that holds `undefined` gives me, and gives the same bytes back when it is written.

There is one instance of me:

YUndefined default
"
Class {
	#name : 'YUndefined',
	#superclass : 'Object',
	#classInstVars : [
		'default'
	],
	#category : 'Yjs-Core-Values',
	#package : 'Yjs-Core',
	#tag : 'Values'
}

{ #category : 'accessing' }
YUndefined class >> default [

	^ default ifNil: [ default := super new ]
]

{ #category : 'instance creation' }
YUndefined class >> new [
	"There is one value `undefined`."

	^ self default
]

{ #category : 'visiting' }
YUndefined >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitUndefined: self
]

{ #category : 'copying' }
YUndefined >> copy [

	^ self
]

{ #category : 'copying' }
YUndefined >> deepCopy [

	^ self
]

{ #category : 'printing' }
YUndefined >> printOn: aStream [

	aStream nextPutAll: 'undefined'
]
