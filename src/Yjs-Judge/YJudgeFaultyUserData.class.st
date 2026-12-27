"
I go wrong on purpose, to see that the comparison with Yjs notices it. `fault` says how:

- #writerBlamed says that who wrote a text removed it.
- #recordedTwice records under my label also what others deleted, and they did that already.
- #shiftedRange looks one element too far when the text has a character that takes two elements.

"
Class {
	#name : 'YJudgeFaultyUserData',
	#superclass : 'YPermanentUserData',
	#instVars : [
		'fault'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'initialization' }
YJudgeFaultyUserData >> fault: aSymbol [

	fault := aSymbol
]

{ #category : 'private' }
YJudgeFaultyUserData >> isAfterWideAt: anId [
	"Answer whether the text up to here has a character that takes two elements."

	| item |
	item := document store structAt: anId.
	[ item isNil ] whileFalse: [
			(self isWide: item content) ifTrue: [ ^ true ].
			item := item left ].
	^ false
]

{ #category : 'private' }
YJudgeFaultyUserData >> isWide: aContent [

	^ aContent isText and: [
		  (YUtf16 stringFrom: (aContent unitsFrom: 1 to: aContent length)) anySatisfy: [ :each | each asInteger > 16rFFFF ] ]
]

{ #category : 'asking' }
YJudgeFaultyUserData >> labelsOfDeleted: anId length: anInteger do: aBlock [

	fault = #writerBlamed ifTrue: [ ^ aBlock value: anId clock value: anInteger value: (self labelsOfClient: anId client) ].
	(fault = #shiftedRange and: [ self isAfterWideAt: anId ]) ifFalse: [ ^ super labelsOfDeleted: anId length: anInteger do: aBlock ].
	super
		labelsOfDeleted: (YId client: anId client clock: anId clock + 1)
		length: anInteger
		do: [ :start :length :labels | aBlock value: start - 1 value: length value: labels ]
]

{ #category : 'private - writing' }
YJudgeFaultyUserData >> noteTransaction: aTransaction [

	(fault = #recordedTwice and: [ aTransaction isLocal not and: [ aTransaction deleteSet isEmpty not ] ]) ifFalse: [
		^ super noteTransaction: aTransaction ].
	mappings do: [ :each | self later: [ self write: [ each record addDeletions: aTransaction deleteSet ] ] ]
]
