"
I go wrong on purpose, to see that a YJudgeFormattingLog notices it. I say that who wrote the last mark in front of a text formatted it. But Yjs writes a mark behind each range too, which sets the value of somebody else again.
"
Class {
	#name : 'YJudgeFaultyComparisonReader',
	#superclass : 'YTextComparisonReader',
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'private' }
YJudgeFaultyComparisonReader >> attributionOf: aString [

	| mark |
	mark := (formats stateOf: aString) mark.
	(mark isNil or: [ before snapshot knows: mark item ]) ifTrue: [ ^ super attributionOf: aString ].
	^ self insertionOf: mark client
]
