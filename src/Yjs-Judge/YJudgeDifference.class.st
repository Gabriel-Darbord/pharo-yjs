"
I tell that Pharo and Yjs did not do the same.
"
Class {
	#name : 'YJudgeDifference',
	#superclass : 'Error',
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'signalling' }
YJudgeDifference class >> check: anObject against: anotherObject for: aString [
	"Compare as JSON, which tells apart what is equal in Pharo and not in JavaScript."

	| here there |
	here := YJsonWriter stringFrom: anObject.
	there := YJsonWriter stringFrom: anotherObject.
	here = there ifTrue: [ ^ self ].
	self signal: (String streamContents: [ :stream |
				 stream
					 nextPutAll: aString;
					 lf;
					 nextPutAll: here;
					 lf;
					 nextPutAll: there ])
]
