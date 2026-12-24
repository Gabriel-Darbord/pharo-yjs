"
I find out what a transaction changed in a YText, for a YTextEvent.

I walk through all items of the text and note for each what happened: it came, it went, or it stayed. A formatting mark that came or went changes the attributes of what stayed behind it: `currentAttributes` hold now, `oldAttributes` held before, and `changedAttributes` is the difference.

I write the answer twice: `delta` counts characters, `unitDelta` UTF-16 units.

Reference: `YText.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YTextChangeReader',
	#superclass : 'Object',
	#instVars : [
		'event',
		'text',
		'transaction',
		'delta',
		'unitDelta',
		'action',
		'content',
		'count',
		'units',
		'currentAttributes',
		'oldAttributes',
		'changedAttributes'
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

	^ delta
]

{ #category : 'private' }
YTextChangeReader >> finish [

	action == #insert ifTrue: [ self insert: content contents ].
	action == #delete ifTrue: [
			delta delete: count.
			unitDelta delete: units ].
	action == #retain ifTrue: [
			| attributes |
			attributes := changedAttributes isNotEmpty ifTrue: [ changedAttributes copy ].
			delta retain: count attributes: attributes.
			unitDelta retain: units attributes: attributes ].
	action := nil.
	count := 0.
	units := 0
]

{ #category : 'private' }
YTextChangeReader >> finishRetention [

	action == #retain ifTrue: [ self finish ]
]

{ #category : 'initialization' }
YTextChangeReader >> initialize [

	super initialize.
	delta := YDelta new.
	unitDelta := YDelta new.
	count := 0.
	units := 0.
	currentAttributes := OrderedDictionary new.
	oldAttributes := OrderedDictionary new.
	changedAttributes := OrderedDictionary new
]

{ #category : 'private' }
YTextChangeReader >> insert: anObject [

	| attributes |
	attributes := currentAttributes reject: [ :each | each isNil ].
	attributes := attributes isNotEmpty ifTrue: [ attributes ].
	delta insertElement: anObject attributes: attributes.
	unitDelta insertElement: anObject attributes: attributes
]

{ #category : 'private' }
YTextChangeReader >> is: aMark setIn: aDictionary [

	^ YValue is: (aDictionary at: aMark key ifAbsent: [ nil ]) flatSameAs: aMark value
]

{ #category : 'private' }
YTextChangeReader >> note: aSymbol of: aContent [

	action == aSymbol ifFalse: [
			self finish.
			action := aSymbol ].
	count := count + aContent characterLength.
	units := units + aContent length
]

{ #category : 'private' }
YTextChangeReader >> noteInsertion: aContent [
	"Text that follows text goes into the same operation. Everything else has an operation of its own."

	aContent isText ifFalse: [
			self finish.
			^ self insert: aContent lastValue ].
	action == #insert ifFalse: [
			self finish.
			action := #insert.
			content := WriteStream on: String new ].
	content nextPutAll: aContent string
]

{ #category : 'reading' }
YTextChangeReader >> read [
	"A mark that turns out to be superfluous is deleted on the way, as Yjs does. The transaction of the event is over by now, so this is done in one of its own."

	event transaction document transact: [ :own |
			transaction := own.
			text itemsDo: [ :each |
					each content isFormat
						ifTrue: [ self readMark: each ]
						ifFalse: [ each isCountable ifTrue: [ self readContent: each ] ] ].
			self finish.
			delta withoutLastRetention.
			unitDelta withoutLastRetention ]
]

{ #category : 'reading' }
YTextChangeReader >> readContent: anItem [

	(event adds: anItem) ifTrue: [ ^ (event deletes: anItem) ifFalse: [ self noteInsertion: anItem content ] ].
	(event deletes: anItem) ifTrue: [ ^ self note: #delete of: anItem content ].
	anItem isDeleted ifFalse: [ self note: #retain of: anItem content ]
]

{ #category : 'reading' }
YTextChangeReader >> readDeletedMark: aMark [

	oldAttributes at: aMark key put: aMark value.
	(self is: aMark setIn: currentAttributes) ifTrue: [ ^ self ].
	self finishRetention.
	changedAttributes at: aMark key put: (currentAttributes at: aMark key ifAbsent: [ nil ])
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
	action = #insert ifTrue: [ self finish ].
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

{ #category : 'initialization' }
YTextChangeReader >> setEvent: aTextEvent [

	event := aTextEvent.
	text := aTextEvent target
]

{ #category : 'accessing' }
YTextChangeReader >> unitDelta [

	^ unitDelta
]
