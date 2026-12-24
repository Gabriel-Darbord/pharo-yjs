"
I hold a piece of text, as UTF-16 code units: see YUtf16.

The text is in `buffer`, behind the first `start` places, and has `length` units. There may be room behind it, so that joining one letter after the other does not copy the whole text each time. There may be room before it, so that cutting off one letter after the other does not either: when I am cut, the longer part keeps the buffer. No two of us have the same buffer. `characterLength` is the number of Pharo characters, or nil when it must be counted.
"
Class {
	#name : 'YContentString',
	#superclass : 'YContent',
	#instVars : [
		'buffer',
		'length',
		'characterLength',
		'start'
	],
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'instance creation' }
YContentString class >> units: aString [
	"Answer an instance with a text given as UTF-16 code units. It takes aString over, so nobody else may change it."

	^ self new setUnits: aString
]

{ #category : 'accessing' }
YContentString >> characterLength [

	^ characterLength ifNil: [ characterLength := length - (self pairsUpTo: length) ]
]

{ #category : 'accessing' }
YContentString >> charactersForUnits: anInteger [
	"Answer how many characters my first anInteger units are."

	^ self hasPairs
		  ifTrue: [ anInteger - (self pairsUpTo: anInteger) ]
		  ifFalse: [ anInteger ]
]

{ #category : 'private' }
YContentString >> copyPartFrom: first to: last [
	"Have only this part of my text, in a buffer of its own."

	self setUnits: (self unitsFrom: first to: last)
]

{ #category : 'private' }
YContentString >> copyUnitsTo: aString after: position [

	aString
		replaceFrom: position + 1
		to: position + length
		with: buffer
		startingAt: start + 1
]

{ #category : 'testing' }
YContentString >> cutsPairAt: anInteger [

	^ YUtf16 isHigh: (buffer at: start + anInteger) asInteger
]

{ #category : 'private' }
YContentString >> fitBuffer [
	"Have no room that is empty."

	buffer := self units.
	start := 0
]

{ #category : 'testing' }
YContentString >> hasPairs [

	^ self characterLength < length
]

{ #category : 'integration' }
YContentString >> integrateItem: anItem in: aTransaction [

	self hasPairs ifTrue: [ anItem parent beWithPairs ]
]

{ #category : 'joining' }
YContentString >> isMergeable [

	^ true
]

{ #category : 'testing' }
YContentString >> isText [

	^ true
]

{ #category : 'private' }
YContentString >> isWide [

	^ buffer isWideString
]

{ #category : 'private' }
YContentString >> keepPartFrom: first to: last without: aContent [
	"Have only this part of my text, in the same buffer unless most of it is empty then. aContent has the other part."

	characterLength := self characterLength - aContent characterLength.
	start := start + first - 1.
	length := last - first + 1.
	buffer size > (2 * length) ifTrue: [ self fitBuffer ]
]

{ #category : 'accessing' }
YContentString >> length [

	^ length
]

{ #category : 'private' }
YContentString >> makeRoomFor: size wide: aBoolean [
	"Have a buffer for size units, of a kind that can take them."

	| larger |
	(start + size <= buffer size and: [ self isWide or: [ aBoolean not ] ]) ifTrue: [ ^ self ].
	larger := (self isWide or: [ aBoolean ])
		          ifTrue: [ WideString new: size + (size // 2) ]
		          ifFalse: [ ByteString new: size + (size // 2) ].
	self copyUnitsTo: larger after: 0.
	buffer := larger.
	start := 0
]

{ #category : 'joining' }
YContentString >> mergeWith: aContent [
	"A character that takes two units is never in both of us: see splitAt: and YTextColumnReader."

	| joined |
	joined := length + aContent length.
	characterLength := self characterLength + aContent characterLength.
	self makeRoomFor: joined wide: aContent isWide.
	aContent copyUnitsTo: buffer after: start + length.
	length := joined
]

{ #category : 'obfuscating' }
YContentString >> obfuscateWith: anObfuscator [

	self setUnits: (String new: length withAll: (Character digitValue: anObfuscator count \\ 10))
]

{ #category : 'private' }
YContentString >> pairsUpTo: anInteger [

	^ YUtf16 pairsIn: buffer from: start + 1 to: start + anInteger
]

{ #category : 'copying' }
YContentString >> postCopy [

	super postCopy.
	self fitBuffer
]

{ #category : 'printing' }
YContentString >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: self string;
		nextPut: $)
]

{ #category : 'accessing' }
YContentString >> ref [

	^ 4
]

{ #category : 'private' }
YContentString >> replacePairAt: anInteger [

	(YUtf16 isLow: (buffer at: start + anInteger + 1) asInteger) ifTrue: [ characterLength := self characterLength + 1 ].
	buffer
		at: start + anInteger put: (Character value: YUtf16 replacementCode);
		at: start + anInteger + 1 put: (Character value: YUtf16 replacementCode)
]

{ #category : 'initialization' }
YContentString >> setUnits: aString [

	buffer := aString.
	start := 0.
	length := aString size.
	characterLength := aString isWideString ifFalse: [ length ]
]

{ #category : 'joining' }
YContentString >> splitAt: anInteger [
	"A cut between the two halves of a pair leaves U+FFFD on both sides, as in Yjs: half a character cannot be written. The shorter part gets a buffer of its own and the longer one keeps mine, so that many cuts in a long text do not copy it each time."

	| rest end |
	(self cutsPairAt: anInteger) ifTrue: [ self replacePairAt: anInteger ].
	end := length.
	rest := self shallowCopy.
	anInteger < (end - anInteger)
		ifTrue: [
				self copyPartFrom: 1 to: anInteger.
				rest keepPartFrom: anInteger + 1 to: end without: self ]
		ifFalse: [
				rest copyPartFrom: anInteger + 1 to: end.
				self keepPartFrom: 1 to: anInteger without: rest ].
	^ rest
]

{ #category : 'accessing' }
YContentString >> string [
	"Answer my text as Pharo characters."

	^ YUtf16 stringFrom: self units
]

{ #category : 'accessing' }
YContentString >> units [
	"Answer my text as UTF-16 code units."

	^ self unitsFrom: 1 to: length
]

{ #category : 'positions' }
YContentString >> unitsForCharacters: anInteger [
	"Answer how many of my units the first anInteger characters take."

	^ self hasPairs
		  ifTrue: [ YUtf16 unitsFor: anInteger charactersIn: buffer from: start + 1 ]
		  ifFalse: [ anInteger ]
]

{ #category : 'accessing' }
YContentString >> unitsFrom: first to: last [

	^ buffer copyFrom: start + first to: start + last
]

{ #category : 'accessing' }
YContentString >> values [
	"Answer my units, each as a text of its own."

	^ self units asArray collect: [ :each | each asString ]
]

{ #category : 'writing' }
YContentString >> writeOn: anEncoder from: offset [

	anEncoder writeUnits: (self unitsFrom: offset + 1 to: length)
]
