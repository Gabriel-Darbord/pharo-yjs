"
I hold a piece of text, as UTF-16 code units: see YUtf16.

`buffer` may have room behind the text, so that joining one letter after the other does not copy the whole text each time. `characterLength` is the number of Pharo characters, or nil when it must be counted again.
"
Class {
	#name : 'YContentString',
	#superclass : 'YContent',
	#instVars : [
		'buffer',
		'length',
		'characterLength'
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

	^ characterLength ifNil: [ characterLength := length - (YUtf16 pairsIn: buffer upTo: length) ]
]

{ #category : 'accessing' }
YContentString >> charactersForUnits: anInteger [
	"Answer how many characters my first anInteger units are."

	^ self characterLength = length
		  ifTrue: [ anInteger ]
		  ifFalse: [ anInteger - (YUtf16 pairsIn: buffer upTo: anInteger) ]
]

{ #category : 'private' }
YContentString >> copyUnitsTo: aString after: position [

	aString
		replaceFrom: position + 1
		to: position + length
		with: buffer
		startingAt: 1
]

{ #category : 'testing' }
YContentString >> cutsPairAt: anInteger [

	^ YUtf16 isHigh: (buffer at: anInteger) asInteger
]

{ #category : 'testing' }
YContentString >> hasPairs [

	^ self characterLength < length
]

{ #category : 'integration' }
YContentString >> integrateItem: anItem in: aTransaction [

	self hasPairs ifTrue: [ anItem parent beWithPairs ]
]

{ #category : 'testing' }
YContentString >> isText [

	^ true
]

{ #category : 'private' }
YContentString >> isWide [

	^ buffer isWideString
]

{ #category : 'accessing' }
YContentString >> length [

	^ length
]

{ #category : 'private' }
YContentString >> makeRoomFor: size wide: aBoolean [
	"Have a buffer for size units, of a kind that can take them."

	| larger |
	(size <= buffer size and: [ self isWide or: [ aBoolean not ] ]) ifTrue: [ ^ self ].
	larger := (self isWide or: [ aBoolean ])
		          ifTrue: [ WideString new: size + (size // 2) ]
		          ifFalse: [ ByteString new: size + (size // 2) ].
	self copyUnitsTo: larger after: 0.
	buffer := larger
]

{ #category : 'joining' }
YContentString >> mergeWith: aContent [
	"A character that takes two units is never in both of us: see splitAt: and YTextColumnReader."

	| joined |
	joined := length + aContent length.
	characterLength := self characterLength + aContent characterLength.
	self makeRoomFor: joined wide: aContent isWide.
	aContent copyUnitsTo: buffer after: length.
	length := joined.
	^ true
]

{ #category : 'obfuscating' }
YContentString >> obfuscateWith: anObfuscator [

	self setUnits: (String new: length withAll: (Character digitValue: anObfuscator count \\ 10))
]

{ #category : 'copying' }
YContentString >> postCopy [

	super postCopy.
	buffer := self units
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

{ #category : 'initialization' }
YContentString >> setUnits: aString [

	buffer := aString.
	length := aString size.
	aString isWideString ifFalse: [ characterLength := length ]
]

{ #category : 'joining' }
YContentString >> splitAt: anInteger [
	"A cut between the two halves of a pair leaves U+FFFD on both sides, as in Yjs: half a character cannot be written."

	| rest replacement |
	rest := buffer copyFrom: anInteger + 1 to: length.
	length := anInteger.
	(self cutsPairAt: anInteger) ifTrue: [
			replacement := Character value: YUtf16 replacementCode.
			buffer at: anInteger put: replacement.
			rest at: 1 put: replacement ].
	characterLength := self isWide ifFalse: [ length ].
	^ self class units: rest
]

{ #category : 'accessing' }
YContentString >> string [
	"Answer my text as Pharo characters."

	^ YUtf16 stringFrom: self units
]

{ #category : 'accessing' }
YContentString >> units [
	"Answer my text as UTF-16 code units."

	^ buffer copyFrom: 1 to: length
]

{ #category : 'positions' }
YContentString >> unitsForCharacters: anInteger [
	"Answer how many of my units the first anInteger characters take."

	^ self characterLength = length
		  ifTrue: [ anInteger ]
		  ifFalse: [ YUtf16 unitsFor: anInteger charactersIn: buffer ]
]

{ #category : 'accessing' }
YContentString >> unitsFrom: start to: end [

	^ buffer copyFrom: start to: end
]

{ #category : 'accessing' }
YContentString >> values [
	"Answer my units, each as a text of its own."

	^ self units asArray collect: [ :each | each asString ]
]

{ #category : 'writing' }
YContentString >> writeOn: anEncoder from: offset [

	anEncoder writeUnits: (buffer copyFrom: offset + 1 to: length)
]
