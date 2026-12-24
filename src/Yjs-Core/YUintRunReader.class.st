"
I read what YUintRunWriter writes.
"
Class {
	#name : 'YUintRunReader',
	#superclass : 'YRunReader',
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'private' }
YUintRunReader >> readRun [

	value := reader readInt abs.
	count := reader isNegative
		         ifTrue: [ reader readUint + 2 ]
		         ifFalse: [ 1 ]
]
