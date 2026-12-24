"
I read what YByteRunWriter writes. The last byte goes on without end.
"
Class {
	#name : 'YByteRunReader',
	#superclass : 'YRunReader',
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'private' }
YByteRunReader >> readRun [

	value := reader readByte.
	count := reader atEnd
		         ifTrue: [ -1 ]
		         ifFalse: [ reader readUint + 1 ]
]
