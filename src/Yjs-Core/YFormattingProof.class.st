"
I find out whether the people with one label chose the value that an attribute has at a place in the text. A YFormattingState says who can have done it. But when two people work offline, their ranges can meet and leave a value that none of them chose. Then a YTextComparison must not name one of them alone.

For example, a word is red. Offline, one person makes it blue, and another one makes the word before it red. When both changes meet, the word can have no color at all. The first person did change it, but not to this.

I go back through the marks in front of the place, and look for what shows that the label chose the value:

- The place is in a range that the label set to this value.
- The label wrote a mark with this value that belongs to no pair.
- The label removed a mark with another value, so that an older one shows again, or none.

A mark in between that says something else, and that the label did not remove, speaks against it. When I cannot decide, I answer false, and then somebody unknown is named too. So I say it more often than it is so.

	(YFormattingProof that: 'user a' chose: aFormattingState) isGiven

`unseen` are marks with this value of which nothing shows that the label knew them. `isSettled` says that the end of a range of the label gives the value here, so what stands in front of it has no effect any more. `answer` is nil until a mark decides.
"
Class {
	#name : 'YFormattingProof',
	#superclass : 'Object',
	#instVars : [
		'state',
		'label',
		'unseen',
		'isSettled',
		'answer'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YFormattingProof class >> that: aString chose: aFormattingState [

	^ self new setLabel: aString state: aFormattingState
]

{ #category : 'testing' }
YFormattingProof >> canHaveRemoved: aMark [
	"When nobody is recorded, it can have been everybody."

	| labels |
	(state isPresent: aMark) ifTrue: [ ^ false ].
	labels := state labelsOfRemoverOf: aMark.
	^ labels isEmpty or: [ labels includes: label ]
]

{ #category : 'testing' }
YFormattingProof >> hasRemovedAnotherValue [
	"Answer whether the label removed a mark that said something else, and wanted to. Yjs also removes marks that are of no use any more."

	^ state passed anySatisfy: [ :each |
			  (state holds: each) not and: [
				  (self canHaveRemoved: each) and: [ (state isBesideRemovedText: each) not and: [ state wasOfUse: each ] ] ] ]
]

{ #category : 'testing' }
YFormattingProof >> hasSeen: aMark [
	"Answer whether the label knew aMark. Who removed a mark had all that the same client wrote before it."

	(state isNew: aMark) ifFalse: [ ^ true ].
	^ (state isPresent: aMark) and: [
			  state passed anySatisfy: [ :each |
				  each client = aMark client and: [ each clock > aMark clock and: [ self hasSurelyRemoved: each ] ] ] ]
]

{ #category : 'testing' }
YFormattingProof >> hasSet: aMark [

	^ (state isNew: aMark) and: [ (state labelsOfWriterOf: aMark) includes: label ]
]

{ #category : 'testing' }
YFormattingProof >> hasSurelyRemoved: aMark [
	"Answer whether the label removed aMark, and no other label did it too."

	^ (state isPresent: aMark) not and: [ (state labelsOfRemoverOf: aMark) = { label } ]
]

{ #category : 'initialization' }
YFormattingProof >> initialize [

	super initialize.
	unseen := OrderedCollection new.
	isSettled := false
]

{ #category : 'testing' }
YFormattingProof >> isEndedByItsClient: aMark [
	"Answer whether one of the marks behind aMark that the label did not know ends it."

	^ unseen anySatisfy: [ :each | each client = aMark client and: [ each opener == aMark or: [ each clock < aMark clock ] ] ]
]

{ #category : 'testing' }
YFormattingProof >> isGiven [
	"Go back from this place, mark by mark, until one of them decides. When the state does not keep all of them, nothing shows that there was no value before."

	state passed reverseDo: [ :each |
			(self hasSet: each)
				ifTrue: [ self readOwn: each ]
				ifFalse: [ self readOther: each ].
			answer ifNotNil: [ ^ answer ] ].
	^ (isSettled or: [ state holdsNothing and: [ state isShortened not ] ]) and: [ self hasRemovedAnotherValue ]
]

{ #category : 'reading' }
YFormattingProof >> readOther: aMark [
	"Somebody else wrote aMark, or it is old. When it says what holds here, and the label knew it, the value shows because the label removed another one. When it says another value, only its own client may have ended it. The label did not choose that somebody's range ends here."

	(isSettled or: [ self hasSurelyRemoved: aMark ]) ifTrue: [ ^ self ].
	(state holds: aMark) ifFalse: [
			((self canHaveRemoved: aMark) or: [ (self isEndedByItsClient: aMark) not ]) ifTrue: [ answer := false ].
			^ self ].
	(self canHaveRemoved: aMark) ifTrue: [ ^ self ].
	(self hasSeen: aMark)
		ifTrue: [ answer := self hasRemovedAnotherValue ]
		ifFalse: [ unseen add: aMark ]
]

{ #category : 'reading' }
YFormattingProof >> readOwn: aMark [
	"The label wrote aMark. When it says another value, the label must have removed it again. Otherwise somebody else ended what the label wanted here. When it is just the end of a range, it does not show that the label chose the value."

	(state holds: aMark) ifFalse: [
			(isSettled or: [ self hasSurelyRemoved: aMark ]) ifFalse: [ answer := false ].
			^ self ].
	(state isInRangeOf: aMark) ifTrue: [ ^ answer := true ].
	(state isPresent: aMark) ifFalse: [ ^ self ].
	isSettled := true.
	aMark isPaired ifFalse: [ answer := true ]
]

{ #category : 'initialization' }
YFormattingProof >> setLabel: aString state: aFormattingState [

	label := aString.
	state := aFormattingState
]
