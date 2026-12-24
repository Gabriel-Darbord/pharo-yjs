"
I find out what a transaction changed in a YText, for a YTextEvent.

I walk through all items of the text and note for each what happened: it came, it went, or it stayed. A formatting mark that came or went changes the attributes of what stayed behind it: `currentAttributes` hold now, `oldAttributes` held before, and `changedAttributes` is the difference.

I write the answer twice, each with a YDeltaBuilder: `characters` counts characters, `units` UTF-16 units. They tell the same, but for a character of two units that JavaScript cut in two. It became two characters, U+FFFD each, and only the one who counts characters can say so: the old one is deleted, and what is left of it inserted.

Reference: `YText.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YTextChangeReader',
	#superclass : 'Object',
	#instVars : [
		'event',
		'text',
		'transaction',
		'units',
		'currentAttributes',
		'oldAttributes',
		'changedAttributes',
		'characters'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'instance creation' }
YTextChangeReader class >> on: aTextEvent [

	^ self new
		  setEvent: aTextEvent;
		  yourself
]

{ #category : 'accessing' }
YTextChangeReader >> delta [

	^ characters delta
]

{ #category : 'private' }
YTextChangeReader >> finishRetention [

	characters finishRetention.
	units finishRetention
]

{ #category : 'private' }
YTextChangeReader >> half [
	"Answer the text that takes the place of half a character."

	^ (Character value: YUtf16 replacementCode) asString
]

{ #category : 'private' }
YTextChangeReader >> halfBefore: anItem [
	"Answer 1 when anItem begins with the second half of a character that was cut, else 0."

	^ (event transaction hasCutPairAt: anItem clock of: anItem client)
		  ifTrue: [ 1 ]
		  ifFalse: [ 0 ]
]

{ #category : 'private' }
YTextChangeReader >> halfBehind: anItem [
	"Answer 1 when anItem ends with the first half of a character that was cut, else 0."

	^ (event transaction hasCutPairAt: anItem endClock of: anItem client)
		  ifTrue: [ 1 ]
		  ifFalse: [ 0 ]
]

{ #category : 'initialization' }
YTextChangeReader >> initialize [

	super initialize.
	currentAttributes := OrderedDictionary new.
	oldAttributes := OrderedDictionary new.
	changedAttributes := OrderedDictionary new.
	characters := YDeltaBuilder current: currentAttributes changed: changedAttributes.
	units := YDeltaBuilder current: currentAttributes changed: changedAttributes
]

{ #category : 'private' }
YTextChangeReader >> is: aMark setIn: aDictionary [

	^ YValue is: (aDictionary at: aMark key ifAbsent: [ nil ]) flatSameAs: aMark value
]

{ #category : 'reading' }
YTextChangeReader >> read [
	"A mark that turns out to be superfluous is deleted on the way, as Yjs does. The transaction of the event is over by now, so this is done in one of its own."

	event transaction document transact: [ :own |
			transaction := own.
			text itemsDo: [ :each |
					each content isFormat
						ifTrue: [ self readMark: each ]
						ifFalse: [ each isCountable ifTrue: [ self readContent: each ] ] ] ]
]

{ #category : 'reading' }
YTextChangeReader >> readContent: anItem [
	"What came and went in the same transaction is not told."

	| isNew isGone |
	isNew := event adds: anItem.
	isGone := event deletes: anItem.
	(isNew and: [ isGone not ]) ifTrue: [ self readInsertionOf: anItem content ].
	(isGone and: [ isNew not ]) ifTrue: [ self readDeletionOf: anItem ].
	(isNew or: [ anItem isDeleted ]) ifFalse: [ self readRetentionOf: anItem ]
]

{ #category : 'reading' }
YTextChangeReader >> readDeletedMark: aMark [

	oldAttributes at: aMark key put: aMark value.
	(self is: aMark setIn: currentAttributes) ifTrue: [ ^ self ].
	self finishRetention.
	changedAttributes at: aMark key put: (currentAttributes at: aMark key ifAbsent: [ nil ])
]

{ #category : 'reading' }
YTextChangeReader >> readDeletionOf: anItem [
	"Two halves of a character that was cut were one character before. The first half counts for both."

	units delete: anItem length.
	characters delete: anItem content characterLength - (self halfBefore: anItem)
]

{ #category : 'reading' }
YTextChangeReader >> readInsertionOf: aContent [

	aContent isText ifFalse: [
			characters insertElement: aContent lastValue.
			^ units insertElement: aContent lastValue ].
	characters insertText: aContent string.
	units insertText: aContent string
]

{ #category : 'reading' }
YTextChangeReader >> readMark: anItem [

	(event adds: anItem)
		ifTrue: [ (event deletes: anItem) ifFalse: [ self readNewMark: anItem ] ]
		ifFalse: [
				(event deletes: anItem)
					ifTrue: [ self readDeletedMark: anItem content ]
					ifFalse: [ anItem isDeleted ifFalse: [ self readOldMark: anItem ] ] ].
	anItem isDeleted ifTrue: [ ^ self ].
	characters finishInsertion.
	units finishInsertion.
	anItem content applyTo: currentAttributes
]

{ #category : 'reading' }
YTextChangeReader >> readNewMark: anItem [

	| mark |
	mark := anItem content.
	(self is: mark setIn: currentAttributes) ifTrue: [ ^ mark value ifNotNil: [ anItem deleteIn: transaction ] ].
	self finishRetention.
	(self is: mark setIn: oldAttributes)
		ifTrue: [ changedAttributes removeKey: mark key ifAbsent: [ ] ]
		ifFalse: [ changedAttributes at: mark key put: mark value ]
]

{ #category : 'reading' }
YTextChangeReader >> readOldMark: anItem [

	| mark |
	mark := anItem content.
	oldAttributes at: mark key put: mark value.
	(changedAttributes includesKey: mark key) ifFalse: [ ^ self ].
	(self is: mark setIn: changedAttributes) ifTrue: [ ^ mark value ifNotNil: [ anItem deleteIn: transaction ] ].
	self finishRetention.
	mark value ifNil: [ changedAttributes removeKey: mark key ] ifNotNil: [ :value | changedAttributes at: mark key put: value ]
]

{ #category : 'reading' }
YTextChangeReader >> readRetentionOf: anItem [
	"A character that was cut in two is not there any more, and each half that is left is a new one. Yjs says nothing of it, and `unitDelta` neither."

	| before behind |
	units retain: anItem length.
	before := self halfBefore: anItem.
	behind := self halfBehind: anItem.
	before = 1 ifTrue: [ characters insertText: self half ].
	characters retain: anItem content characterLength - before - behind.
	behind = 1 ifTrue: [
			characters
				delete: 1;
				insertText: self half ]
]

{ #category : 'initialization' }
YTextChangeReader >> setEvent: aTextEvent [

	event := aTextEvent.
	text := aTextEvent target
]

{ #category : 'accessing' }
YTextChangeReader >> unitDelta [

	^ units delta
]
