"
I write each byte with the length of its run, but leave out the length of the last run: it goes on for as long as somebody reads. I am `RleEncoder` of lib0.
"
Class {
	#name : 'YByteRunWriter',
	#superclass : 'YRunWriter',
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'accessing' }
YByteRunWriter >> contents [

	^ writer contents
]

{ #category : 'initialization' }
YByteRunWriter >> initialize [

	super initialize.
	value := nil
]

{ #category : 'private' }
YByteRunWriter >> startRun: anInteger [

	writer writeByte: anInteger
]

{ #category : 'private' }
YByteRunWriter >> writeRun [

	count > 0 ifTrue: [ writer writeUint: count - 1 ]
]
