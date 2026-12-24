"
I write a number that stands alone as it is. A number that is repeated gets a minus sign, and its count follows. I am `UintOptRleEncoder` of lib0.
"
Class {
	#name : 'YUintRunWriter',
	#superclass : 'YRunWriter',
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'private' }
YUintRunWriter >> writeRun [

	count = 0 ifTrue: [ ^ self ].
	writer writeInt: value negative: count > 1.
	count > 1 ifTrue: [ writer writeUint: count - 2 ]
]
