"
I write how much each number differs from the one before. Equal differences in a row are a run, so 1, 2, 3, 4 takes two bytes. The lowest bit of a difference tells whether a count follows. I am `IntDiffOptRleEncoder` of lib0.
"
Class {
	#name : 'YDifferenceRunWriter',
	#superclass : 'YRunWriter',
	#instVars : [
		'difference'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'private' }
YDifferenceRunWriter >> continuesWith: anInteger [

	^ anInteger - value = difference
]

{ #category : 'initialization' }
YDifferenceRunWriter >> initialize [

	super initialize.
	difference := 0
]

{ #category : 'private' }
YDifferenceRunWriter >> startRun: anInteger [

	difference := anInteger - value
]

{ #category : 'private' }
YDifferenceRunWriter >> writeRun [

	count = 0 ifTrue: [ ^ self ].
	writer writeInt: difference * 2 + (1 min: count - 1).
	count > 1 ifTrue: [ writer writeUint: count - 2 ]
]
