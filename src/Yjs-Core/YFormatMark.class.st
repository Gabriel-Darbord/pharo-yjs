"
I am a mark in a text that says which value an attribute has from there on, for a YFormattingReader. Yjs writes most of them in pairs: the first, the `opener`, sets the value that somebody chose, and the second, the `closer`, sets the earlier value again behind the range.

Nothing in the format tells which is which, so I may have no partner. Then I can be the one or the other. `isRepeating` says that another mark in front of me in the text has my value. Only then, or when I end the attribute, I can be a closer.

`isRedundant` says that my value held already in front of me. `removers` are the labels of who removed me. I keep them because a comparison asks for them often.
"
Class {
	#name : 'YFormatMark',
	#superclass : 'Object',
	#instVars : [
		'item',
		'opener',
		'closer',
		'place',
		'turn',
		'isRedundant',
		'removers',
		'isRepeating'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YFormatMark class >> item: anItem place: anInteger [

	^ self new setItem: anItem place: anInteger
]

{ #category : 'accessing' }
YFormatMark >> attributeValue [

	^ item content value
]

{ #category : 'testing' }
YFormatMark >> canOpen: aMark [
	"A closer sets again what another mark in front of it said, or ends the attribute."

	^ place < aMark place and: [ (self saysSameAs: aMark) not and: [ (aMark says: nil) or: [ aMark isRepeating ] ] ]
]

{ #category : 'accessing' }
YFormatMark >> client [

	^ item client
]

{ #category : 'accessing' }
YFormatMark >> clock [

	^ item clock
]

{ #category : 'pairing' }
YFormatMark >> closeWith: aMark [
	"aMark ends the range that I begin."

	closer := aMark.
	aMark setOpener: self
]

{ #category : 'accessing' }
YFormatMark >> closer [

	^ closer
]

{ #category : 'testing' }
YFormatMark >> follows: aMark in: aStore [
	"Answer whether the client wrote us in one go: I come right after aMark, or right behind something else that it put into the text just before me."

	aMark client = self client ifFalse: [ ^ false ].
	^ aMark clock + 1 = self clock or: [ self isBehindLastIn: aStore ]
]

{ #category : 'testing' }
YFormatMark >> hasTextSince: aMark [
	"Answer whether our client wrote something else than marks between aMark and me."

	^ self clock - aMark clock > (turn - aMark turn)
]

{ #category : 'initialization' }
YFormatMark >> initialize [

	super initialize.
	isRedundant := isRepeating := false
]

{ #category : 'testing' }
YFormatMark >> isBehindLastIn: aStore [
	"Answer whether I stand right behind what my client wrote just before me. What is inside of a new element was written after the element."

	| origin last |
	origin := item origin.
	(origin isNotNil and: [ origin client = self client ]) ifFalse: [ ^ false ].
	origin clock + 1 = self clock ifTrue: [ ^ true ].
	last := aStore itemAt: (YId client: self client clock: self clock - 1).
	[ last isNil or: [ last id = origin ] ] whileFalse: [ last := last parent ifNotNil: [ :parent | parent item ] ].
	^ last isNotNil
]

{ #category : 'testing' }
YFormatMark >> isPaired [

	^ opener isNotNil or: [ closer isNotNil ]
]

{ #category : 'testing' }
YFormatMark >> isRedundant [

	^ isRedundant
]

{ #category : 'accessing' }
YFormatMark >> isRedundant: aBoolean [

	isRedundant := aBoolean
]

{ #category : 'testing' }
YFormatMark >> isRepeating [

	^ isRepeating
]

{ #category : 'accessing' }
YFormatMark >> isRepeating: aBoolean [

	isRepeating := aBoolean
]

{ #category : 'accessing' }
YFormatMark >> item [

	^ item
]

{ #category : 'accessing' }
YFormatMark >> key [

	^ item content key
]

{ #category : 'accessing' }
YFormatMark >> opener [

	^ opener
]

{ #category : 'accessing' }
YFormatMark >> place [
	"Answer how many marks stand before me in the text."

	^ place
]

{ #category : 'accessing' }
YFormatMark >> removersIn: aComparisonReader [

	^ removers ifNil: [ removers := (aComparisonReader deletionOf: item) labels ]
]

{ #category : 'testing' }
YFormatMark >> says: aValue [

	^ YValue is: self attributeValue flatSameAs: aValue
]

{ #category : 'testing' }
YFormatMark >> saysSameAs: aMark [

	^ self says: aMark attributeValue
]

{ #category : 'initialization' }
YFormatMark >> setItem: anItem place: anInteger [

	item := anItem.
	place := anInteger
]

{ #category : 'initialization' }
YFormatMark >> setOpener: aMark [

	opener := aMark
]

{ #category : 'accessing' }
YFormatMark >> turn [

	^ turn
]

{ #category : 'accessing' }
YFormatMark >> turn: anInteger [
	"Say how many marks its client, or a client before it, wrote until me."

	turn := anInteger
]

{ #category : 'accessing' }
YFormatMark >> valueHash [
	"Marks that say the same have the same one."

	^ YValue flatHashOf: self attributeValue
]
