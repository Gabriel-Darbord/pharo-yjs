"
I write the elements of the binary format of lib0, the library below Yjs: numbers of variable length, texts, bytes and values.

```smalltalk
| bytes |
bytes := YWriter streamContents: [ :writer |
	         writer
		         writeUint: 300;
		         writeString: 'abc';
		         writeAny: { 1. 'two'. nil } ].
bytes. ""#[172 2 3 97 98 99 117 3 125 1 119 3 116 119 111 126]""
```

Reference: `encoding.js` of lib0 0.2.121 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YWriter',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position'
	],
	#classVars : [
		'NonAsciiMap'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'private' }
YWriter class >> nonAsciiMap [
	"For the primitive that looks for the first byte of a set."

	^ NonAsciiMap ifNil: [
			  NonAsciiMap := (ByteArray new: 256)
				                 atAll: (129 to: 256) put: 1;
				                 yourself ]
]

{ #category : 'instance creation' }
YWriter class >> streamContents: aBlock [
	"Answer the bytes that aBlock writes on a new instance of me."

	| writer |
	writer := self new.
	aBlock value: writer.
	^ writer contents
]

{ #category : 'accessing' }
YWriter >> contents [

	^ bytes copyFrom: 1 to: position
]

{ #category : 'private' }
YWriter >> ensure: count [
	"Make room for count more bytes."

	| larger |
	position + count <= bytes size ifTrue: [ ^ self ].
	larger := ByteArray new: (bytes size * 2 max: position + count).
	larger
		replaceFrom: 1
		to: position
		with: bytes
		startingAt: 1.
	bytes := larger
]

{ #category : 'initialization' }
YWriter >> initialize [

	super initialize.
	bytes := ByteArray new: 64.
	position := 0
]

{ #category : 'testing' }
YWriter >> isEmpty [

	^ position = 0
]

{ #category : 'accessing' }
YWriter >> size [
	"Answer the number of bytes written."

	^ position
]

{ #category : 'private' }
YWriter >> utf8From: aString [

	^ self class streamContents: [ :writer |
			  | index code |
			  index := 1.
			  [ index <= aString size ] whileTrue: [
					  code := (aString at: index) asInteger.
					  (code between: 16rD800 and: 16rDFFF) ifTrue: [
							  ((YUtf16 isHigh: code) and: [ index < aString size and: [ YUtf16 isLow: (aString at: index + 1) asInteger ] ])
								  ifTrue: [
										  index := index + 1.
										  code := YUtf16 codeOfHigh: code low: (aString at: index) asInteger ]
								  ifFalse: [ code := YUtf16 replacementCode ] ].
					  writer writeUtf8: code.
					  index := index + 1 ] ]
]

{ #category : 'visiting' }
YWriter >> visitArray: anArray [

	self
		writeByte: 117;
		writeUint: anArray size.
	anArray do: [ :each | self writeAny: each ]
]

{ #category : 'visiting' }
YWriter >> visitBigInt: anInteger [

	self
		writeByte: 122;
		writeUint: (anInteger bitAnd: 16rFFFFFFFFFFFFFFFF) size: 8
]

{ #category : 'visiting' }
YWriter >> visitBoolean: aBoolean [

	self writeByte: (aBoolean
			 ifTrue: [ 120 ]
			 ifFalse: [ 121 ])
]

{ #category : 'visiting' }
YWriter >> visitBytes: aByteArray [

	self
		writeByte: 116;
		writeBytes: aByteArray
]

{ #category : 'visiting' }
YWriter >> visitDictionary: aDictionary [

	self
		writeByte: 118;
		writeUint: aDictionary size.
	aDictionary keysAndValuesDo: [ :key :value |
			self
				writeString: key;
				writeAny: value ]
]

{ #category : 'visiting' }
YWriter >> visitFloat: aFloat [

	(aFloat isFinite and: [ aFloat fractionPart isZero and: [ aFloat abs <= 16r7FFFFFFF ] ]) ifTrue: [
			self writeByte: 125.
			^ self writeInt: aFloat asInteger abs negative: aFloat signBit = 1 ].
	self writeFloat: aFloat
]

{ #category : 'visiting' }
YWriter >> visitInteger: anInteger [
	"JavaScript has one kind of number, exact up to 2^53. A larger integer is a BigInt."

	anInteger abs <= 16r7FFFFFFF ifTrue: [
			self writeByte: 125.
			^ self writeInt: anInteger ].
	anInteger abs <= YValue maximumSafeInteger
		ifTrue: [ self writeFloat: anInteger asFloat ]
		ifFalse: [ self visitBigInt: anInteger ]
]

{ #category : 'visiting' }
YWriter >> visitNil [

	self writeByte: 126
]

{ #category : 'visiting' }
YWriter >> visitOther: anObject [

	YValueError signal: 'A document has no place for ' , anObject printString
]

{ #category : 'visiting' }
YWriter >> visitString: aString [

	self
		writeByte: 119;
		writeString: aString
]

{ #category : 'visiting' }
YWriter >> visitUndefined: anObject [

	self writeByte: 127
]

{ #category : 'writing' }
YWriter >> writeAll: aByteArray [
	"Write the bytes without their number."

	self ensure: aByteArray size.
	bytes
		replaceFrom: position + 1
		to: position + aByteArray size
		with: aByteArray
		startingAt: 1.
	position := position + aByteArray size
]

{ #category : 'writing' }
YWriter >> writeAny: anObject [
	"Write a value with a byte before it that tells its kind."

	anObject acceptYjsVisitor: self
]

{ #category : 'writing' }
YWriter >> writeByte: aByte [

	position = bytes size ifTrue: [ self ensure: 1 ].
	position := position + 1.
	bytes at: position put: aByte
]

{ #category : 'writing' }
YWriter >> writeBytes: aByteArray [
	"Write the number of bytes, then the bytes."

	self
		writeUint: aByteArray size;
		writeAll: aByteArray
]

{ #category : 'private' }
YWriter >> writeFloat: aFloat [
	"Write aFloat in four bytes when that loses nothing, else in eight."

	aFloat isNaN ifTrue: [
			^ self
				  writeByte: 123;
				  writeUint: 16r7FF8000000000000 size: 8 ].
	(Float fromIEEE32Bit: aFloat asIEEE32BitWord) = aFloat
		ifTrue: [
				self
					writeByte: 124;
					writeUint: aFloat asIEEE32BitWord size: 4 ]
		ifFalse: [
				self
					writeByte: 123;
					writeUint: (aFloat basicAt: 1) size: 4;
					writeUint: (aFloat basicAt: 2) size: 4 ]
]

{ #category : 'writing' }
YWriter >> writeId: anId [

	self
		writeUint: anId client;
		writeUint: anId clock
]

{ #category : 'writing' }
YWriter >> writeInt: anInteger [
	"Write a whole number that may be negative."

	self writeInt: anInteger abs negative: anInteger < 0
]

{ #category : 'writing' }
YWriter >> writeInt: anInteger negative: aBoolean [
	"Write a whole number and its sign. The sign is a bit of its own, so that zero can have one as well."

	| rest |
	rest := anInteger bitShift: -6.
	self writeByte: (anInteger bitAnd: 63) + (aBoolean
			 ifTrue: [ 64 ]
			 ifFalse: [ 0 ]) + (rest > 0
			 ifTrue: [ 128 ]
			 ifFalse: [ 0 ]).
	rest > 0 ifTrue: [ self writeUint: rest ]
]

{ #category : 'writing' }
YWriter >> writeString: aString [
	"Write a text as UTF-8, the number of its bytes first. The text may be made of characters or of code units."

	aString isWideString ifTrue: [ ^ self writeBytes: (self utf8From: aString) ].
	(ByteString findFirstInString: aString inSet: self class nonAsciiMap startingAt: 1) = 0 ifFalse: [
		^ self writeBytes: (self utf8From: aString) ].
	self
		writeUint: aString size;
		writeAll: aString
]

{ #category : 'writing' }
YWriter >> writeUint: anInteger [
	"Write a whole number from 0, seven bits in a byte, the lowest first."

	| rest |
	rest := anInteger.
	[ rest > 127 ] whileTrue: [
			self writeByte: (rest bitAnd: 127) + 128.
			rest := rest bitShift: -7 ].
	self writeByte: rest
]

{ #category : 'writing' }
YWriter >> writeUint: anInteger size: count [
	"Write count bytes, the highest first."

	count - 1 to: 0 by: -1 do: [ :index | self writeByte: ((anInteger bitShift: -8 * index) bitAnd: 255) ]
]

{ #category : 'private' }
YWriter >> writeUtf8: aCode [
	"Write the bytes of one character."

	aCode < 16r80 ifTrue: [ ^ self writeByte: aCode ].
	aCode < 16r800
		ifTrue: [ self writeByte: 16rC0 + (aCode bitShift: -6) ]
		ifFalse: [
				aCode < 16r10000
					ifTrue: [ self writeByte: 16rE0 + (aCode bitShift: -12) ]
					ifFalse: [
							self writeByte: 16rF0 + (aCode bitShift: -18).
							self writeByte: 16r80 + ((aCode bitShift: -12) bitAnd: 63) ].
				self writeByte: 16r80 + ((aCode bitShift: -6) bitAnd: 63) ].
	self writeByte: 16r80 + (aCode bitAnd: 63)
]

{ #category : 'writing' }
YWriter >> writeWriter: aWriter [
	"Write what aWriter holds, with its size before it."

	self writeBytes: aWriter contents
]
