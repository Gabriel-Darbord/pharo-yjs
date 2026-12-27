"
I read the marks of a text for a YTextComparisonReader, and tell for each attribute who can have changed it: see YFormattingState.

Before that I look at all marks once, to find those that Yjs wrote as a pair. Who formats a range writes two marks, one at its start and one behind it that sets the earlier value again. The second one must not count as a change, although it can be the newest mark that holds for the text behind the range. No mark says which of the two it is. I take marks for a pair when one client wrote them in one go and the values fit. When there are several ways to make pairs, I take only those that all of them have, and the other marks stay without a partner.

There may be somebody whom I do not know: see isMissingAuthorOf:. A document that collects can have thrown away marks, and two ranges that were set without a network can cross. `authors` is the YTextComparisonReader that asks me. My states ask it who wrote and who removed a mark.
"
Class {
	#name : 'YFormattingReader',
	#superclass : 'Object',
	#instVars : [
		'before',
		'after',
		'marks',
		'isMissingMarks',
		'isMissingMarksHere',
		'states',
		'authors'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YFormattingReader class >> of: aText from: aSnapshot to: anotherSnapshot authors: aComparisonReader [

	^ self new
		  setText: aText
		  before: aSnapshot
		  after: anotherSnapshot
		  authors: aComparisonReader
]

{ #category : 'initialization' }
YFormattingReader >> initialize [

	super initialize.
	marks := IdentityDictionary new.
	states := Dictionary new.
	isMissingMarks := isMissingMarksHere := false
]

{ #category : 'testing' }
YFormattingReader >> isMissingAuthorOf: aString [
	"Answer whether somebody else can have changed the attribute, whom no mark names. When a range says who it was, only something lost beside it matters."

	| state |
	state := self stateOf: aString.
	^ state isCertain
		  ifTrue: [ state isMissingMarks ]
		  ifFalse: [ isMissingMarks or: [ state isCrossed ] ]
]

{ #category : 'private' }
YFormattingReader >> noteRepeating: aCollection [
	"Say to each mark of the text whether one in front of it sets the same attribute to the same value."

	| found |
	found := Dictionary new.
	aCollection do: [ :mark |
			| similar |
			similar := found
				           at: {
						           mark key.
						           mark valueHash }
				           ifAbsentPut: [ OrderedCollection new ].
			mark isRepeating: (similar anySatisfy: [ :each | each saysSameAs: mark ]).
			mark isRepeating ifFalse: [ similar add: mark ] ]
]

{ #category : 'private' }
YFormattingReader >> openersIn: aRun from: anInteger by: step [
	"Go through aRun and answer where the first mark of each pair is."

	| found index |
	found := Set new.
	index := anInteger.
	[ index between: 1 and: aRun size - 1 ] whileTrue: [
			((aRun at: index) canOpen: (aRun at: index + 1)) ifTrue: [
					found add: index.
					index := index + step ].
			index := index + step ].
	^ found
]

{ #category : 'private' }
YFormattingReader >> pair: aRun [
	"aRun has the marks of one attribute that were written in one go, by one change or by several. Pairs follow each other, but a mark can also stand alone. I take for pairs those that come out both when I start at the first mark and when I start at the last one. Of the marks that are left, two around new text are a pair, unless the first one can end another range as well."

	| forth back |
	forth := self openersIn: aRun from: 1 by: 1.
	back := self openersIn: aRun from: aRun size - 1 by: -1.
	(forth select: [ :index | back includes: index ]) do: [ :index | (aRun at: index) closeWith: (aRun at: index + 1) ].
	2 to: aRun size do: [ :index |
			| opener closer |
			opener := aRun at: index - 1.
			closer := aRun at: index.
			((opener isPaired or: [ closer isPaired or: [ forth includes: index - 2 ] ]) not and: [
				 (closer hasTextSince: opener) and: [ opener canOpen: closer ] ]) ifTrue: [ opener closeWith: closer ] ]
]

{ #category : 'private' }
YFormattingReader >> pairAll: aCollection in: aStore [
	"aCollection has all marks of the text, in its order. Look at them in the order in which each client wrote them. Who sets several attributes writes the marks of all of them in one go."

	| run |
	self noteRepeating: aCollection.
	run := OrderedCollection new.
	(aCollection sorted: #client ascending , #clock ascending) withIndexDo: [ :each :index |
			each turn: index.
			(run isEmpty or: [ each follows: run last in: aStore ]) ifFalse: [
					self pairRun: run.
					run := OrderedCollection new ].
			run add: each ].
	self pairRun: run
]

{ #category : 'private' }
YFormattingReader >> pairRun: aRun [
	"Each attribute has pairs of its own."

	(aRun groupedBy: [ :each | each key ]) valuesDo: [ :those | self pair: those ]
]

{ #category : 'reading' }
YFormattingReader >> read: anItem [

	marks at: anItem ifPresent: [ :mark |
			^ (self stateOf: mark key)
				  read: mark;
				  isMissingMarks: isMissingMarksHere ].
	anItem content isCollected ifTrue: [ ^ self readCollected: anItem ].
	(anItem isCountable and: [ after includes: anItem ]) ifTrue: [ isMissingMarksHere := false ]
]

{ #category : 'reading' }
YFormattingReader >> readCollected: anItem [
	"What was gone already in the older revision changed nothing since."

	((after knows: anItem) and: [ (before knows: anItem) not ]) ifFalse: [ ^ self ].
	isMissingMarks := isMissingMarksHere := true.
	states do: [ :each | each isMissingMarks: true ]
]

{ #category : 'initialization' }
YFormattingReader >> setText: aText before: aSnapshot after: anotherSnapshot authors: aComparisonReader [

	| found |
	before := aSnapshot.
	after := anotherSnapshot.
	authors := aComparisonReader.
	found := OrderedCollection new.
	aText itemsDo: [ :each |
			(each content isFormat and: [ after knows: each ]) ifTrue: [
				found add: (marks at: each put: (YFormatMark item: each place: found size)) ] ].
	self pairAll: found in: aText document store
]

{ #category : 'accessing' }
YFormattingReader >> stateOf: aString [
	"Answer what I know at this place about the attribute."

	^ states at: aString ifAbsentPut: [ YFormattingState before: before after: after authors: authors ]
]
