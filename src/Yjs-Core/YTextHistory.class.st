"
I read a YText as it was at a YSnapshot, with its formatting. When there is a `previous` snapshot too, I show what happened between the two: text that came or went has an attribute `ychange` that tells which, and the value is what `changeBlock` answers for #added or #removed and the YId of the text.

Reference: `YText.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YTextHistory',
	#superclass : 'Object',
	#instVars : [
		'text',
		'snapshot',
		'previous',
		'changeBlock',
		'delta',
		'attributes',
		'stream'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'reading' }
YTextHistory class >> deltaOf: aText in: aSnapshot since: anotherSnapshot changes: aBlock [

	^ (self new
		   setText: aText
		   snapshot: aSnapshot
		   previous: anotherSnapshot
		   changeBlock: aBlock) read
]

{ #category : 'private' }
YTextHistory >> flush [

	stream isEmpty ifTrue: [ ^ self ].
	delta insertElement: stream contents attributes: attributes copy.
	stream := WriteStream on: String new
]

{ #category : 'private' }
YTextHistory >> isShown: anItem [

	^ (self isThere: anItem) or: [ self wasThere: anItem ]
]

{ #category : 'private' }
YTextHistory >> isThere: anItem [
	"Answer whether anItem is in the state that I show, which is the present one when there is no snapshot."

	^ snapshot ifNil: [ anItem isDeleted not ] ifNotNil: [ snapshot includes: anItem ]
]

{ #category : 'private' }
YTextHistory >> noteChange: aSymbol of: anItem [
	"Text of the same user that has the same fate stays together, if changeBlock tells the user."

	| current |
	current := attributes at: 'ychange' ifAbsent: [ nil ].
	(current isNotNil and: [
		 (current at: 'user' ifAbsent: [ nil ]) = anItem client and: [ (current at: 'type' ifAbsent: [ nil ]) = aSymbol asString ] ])
		ifTrue: [ ^ self ].
	self flush.
	attributes at: 'ychange' put: (YValue jsonFrom: (changeBlock value: aSymbol value: anItem id))
]

{ #category : 'private' }
YTextHistory >> noteChangeOf: anItem [
	"What was deleted since the last snapshot is shown without a word, as Yjs does: only between two snapshots there is a user who removed something."

	(snapshot isNotNil and: [ (snapshot includes: anItem) not ]) ifTrue: [ ^ self noteChange: #removed of: anItem ].
	(previous isNotNil and: [ (previous includes: anItem) not ]) ifTrue: [ ^ self noteChange: #added of: anItem ].
	(attributes includesKey: 'ychange') ifTrue: [
			self flush.
			attributes removeKey: 'ychange' ]
]

{ #category : 'reading' }
YTextHistory >> read [

	delta := YDelta new.
	attributes := OrderedDictionary new.
	stream := WriteStream on: String new.
	text document
		transact: [ :transaction |
				{
					snapshot.
					previous } do: [ :each | each ifNotNil: [ each cutItemsIn: transaction ] ].
				text itemsDo: [ :each | (self isShown: each) ifTrue: [ self readItem: each ] ].
				self flush ]
		origin: 'cleanup'.
	^ delta
]

{ #category : 'private' }
YTextHistory >> readItem: anItem [

	anItem content isText ifTrue: [
			self noteChangeOf: anItem.
			^ stream nextPutAll: anItem content string ].
	anItem content isFormat ifTrue: [
			(self isThere: anItem) ifTrue: [
					self flush.
					anItem content applyTo: attributes ].
			^ self ].
	anItem isCountable ifTrue: [
			self flush.
			delta insertElement: anItem content lastValue attributes: attributes copy ]
]

{ #category : 'initialization' }
YTextHistory >> setText: aText snapshot: aSnapshot previous: anotherSnapshot changeBlock: aBlock [

	text := aText.
	snapshot := aSnapshot.
	previous := anotherSnapshot.
	changeBlock := aBlock
]

{ #category : 'private' }
YTextHistory >> wasThere: anItem [

	^ previous isNotNil and: [ previous includes: anItem ]
]
