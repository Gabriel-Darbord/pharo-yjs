"
I read what YWriter writes. I signal a YDecodeError when the bytes end too early or are not what they should be, and never read outside of the part I was given.

```smalltalk
(YReader on: #[ 172 2 ]) readUint. ""300""
```

`position` is the index of the last byte read, and `limit` the index of the last byte I may read.

Reference: `decoding.js` of lib0 0.2.121 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YReader',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position',
		'limit',
		'depth',
		'negative'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'instance creation' }
YReader class >> on: aByteArray [

	^ self on: aByteArray from: 1 to: aByteArray size
]

{ #category : 'instance creation' }
YReader class >> on: aByteArray from: start to: end [
	"Answer an instance that reads a part of aByteArray."

	^ self new setBytes: aByteArray from: start to: end
]

{ #category : 'private' }
YReader >> advance: count [
	"Answer the index of the first of the next count bytes, and go behind them."

	| start |
	count > (limit - position) ifTrue: [ self fail: 'The bytes end too early' ].
	start := position + 1.
	position := position + count.
	^ start
]

{ #category : 'testing' }
YReader >> atEnd [

	^ position >= limit
]

{ #category : 'private' }
YReader >> decodeUtf8At: start size: size [
	"Answer the code of the character. Refuse a longer form than needed, half of a surrogate pair and what is above U+10FFFF."

	| code |
	start + size - 1 > position ifTrue: [ self fail: 'A text is not UTF-8' ].
	code := (bytes at: start) bitAnd: (16r7F bitShift: size negated).
	start + 1 to: start + size - 1 do: [ :index |
			| byte |
			byte := bytes at: index.
			(byte bitAnd: 16rC0) = 16r80 ifFalse: [ self fail: 'A text is not UTF-8' ].
			code := (code bitShift: 6) + (byte bitAnd: 16r3F) ].
	(code < (#( 0 16r80 16r800 16r10000 ) at: size) or: [ code > 16r10FFFF or: [ YUtf16 isSurrogate: code ] ]) ifTrue: [
		self fail: 'A text is not UTF-8' ].
	^ code
]

{ #category : 'private' }
YReader >> decodeUtf8From: start asUnits: aBoolean [

	| result index count |
	"One character for each byte that does not continue another, and two units for each character of four bytes."
	count := 0.
	start to: position do: [ :each |
			| byte |
			byte := bytes at: each.
			(byte bitAnd: 16rC0) = 16r80 ifFalse: [
					count := count + (aBoolean & (byte >= 16rF0)
						          ifTrue: [ 2 ]
						          ifFalse: [ 1 ]) ] ].
	result := WideString new: count.
	index := start.
	count := 0.
	[ index <= position ] whileTrue: [
			| code size |
			code := bytes at: index.
			code < 128
				ifTrue: [ index := index + 1 ]
				ifFalse: [
						size := self sizeOfUtf8: code.
						code := self decodeUtf8At: index size: size.
						index := index + size ].
			(aBoolean and: [ code > 16rFFFF ]) ifTrue: [
					result basicAt: (count := count + 1) put: 16rD7C0 + (code bitShift: -10).
					code := 16rDC00 + (code bitAnd: 16r3FF) ].
			result basicAt: (count := count + 1) put: code ].
	^ result isOctetString
		  ifTrue: [ result asOctetString ]
		  ifFalse: [ result ]
]

{ #category : 'private' }
YReader >> fail: aString [

	YDecodeError signal: aString
]

{ #category : 'private' }
YReader >> isAsciiFrom: start [
	"Answer whether the bytes from start to my position are all ASCII. The primitive looks beyond my position, so I use it for long texts only when it can stop there."

	| index |
	position - start < 32 ifTrue: [
			start to: position do: [ :each | (bytes at: each) > 127 ifTrue: [ ^ false ] ].
			^ true ].
	index := ByteString findFirstInString: (bytes copyFrom: start to: position) inSet: YWriter nonAsciiMap startingAt: 1.
	^ index = 0
]

{ #category : 'testing' }
YReader >> isNegative [
	"Answer whether the number that readInt read last has a minus sign."

	^ negative
]

{ #category : 'private' }
YReader >> nest: aBlock [

	| value |
	depth := depth + 1.
	depth > YValue maximumDepth ifTrue: [ YLimitError signal: 'A value is nested too deep' ].
	value := aBlock value.
	depth := depth - 1.
	^ value
]

{ #category : 'reading' }
YReader >> readAny [
	"Read a value. Its first byte tells its kind."

	| kind value |
	kind := self readByte.
	kind = 119 ifTrue: [ ^ self readString ].
	kind = 125 ifTrue: [
			value := self readInt.
			^ (negative and: [ value = 0 ])
				  ifTrue: [ Float negativeZero ]
				  ifFalse: [ value ] ].
	kind = 118 ifTrue: [ ^ self nest: [ self readDictionary ] ].
	kind = 117 ifTrue: [ ^ self nest: [ self readArray ] ].
	kind = 120 ifTrue: [ ^ true ].
	kind = 121 ifTrue: [ ^ false ].
	kind = 126 ifTrue: [ ^ nil ].
	kind = 127 ifTrue: [ ^ YUndefined default ].
	kind = 124 ifTrue: [ ^ YValue numberFrom: (Float fromIEEE32Bit: (self readUintSize: 4)) ].
	kind = 123 ifTrue: [ ^ YValue numberFrom: self readFloat64 ].
	kind = 122 ifTrue: [ ^ self readBigInt ].
	kind = 116 ifTrue: [ ^ self readBytes ].
	self fail: 'A value has an unknown kind: ' , kind printString
]

{ #category : 'private' }
YReader >> readArray [

	| size |
	size := self readUint.
	size > self remaining ifTrue: [ self fail: 'The bytes end too early' ].
	^ (1 to: size) collect: [ :index | self readAny ]
]

{ #category : 'private' }
YReader >> readBigInt [
	"Answer a BigInt. One that could be taken for an ordinary number is answered in a YBigInt."

	| value |
	value := self readUintSize: 8.
	value > 16r7FFFFFFFFFFFFFFF ifTrue: [ value := value - 16r10000000000000000 ].
	^ value abs <= YValue maximumSafeInteger
		  ifTrue: [ YBigInt value: value ]
		  ifFalse: [ value ]
]

{ #category : 'reading' }
YReader >> readByte [

	position >= limit ifTrue: [ self fail: 'The bytes end too early' ].
	position := position + 1.
	^ bytes at: position
]

{ #category : 'reading' }
YReader >> readBytes [
	"Read a number of bytes, then the bytes."

	| start |
	start := self advance: self readUint.
	^ bytes copyFrom: start to: position
]

{ #category : 'private' }
YReader >> readDictionary [

	| result |
	result := OrderedDictionary new.
	self readUint timesRepeat: [
			| key value |
			key := self readString.
			value := self readAny.
			(YValue losesKey: key) ifFalse: [ result at: key put: value ] ].
	^ YValue sortKeys: result
]

{ #category : 'private' }
YReader >> readFloat64 [

	| high low |
	high := self readUintSize: 4.
	low := self readUintSize: 4.
	^ (Float basicNew: 2)
		  basicAt: 1 put: high;
		  basicAt: 2 put: low;
		  * 1.0
]

{ #category : 'reading' }
YReader >> readId [

	^ YId client: self readUint clock: self readUint
]

{ #category : 'reading' }
YReader >> readInt [
	"Read a whole number that may be negative. The sign is a bit of its own: isNegative tells it, also for zero."

	| byte value |
	byte := self readByte.
	negative := (byte bitAnd: 64) ~= 0.
	value := byte bitAnd: 63.
	byte >= 128 ifTrue: [ value := self readUintFrom: value shift: 6 ].
	^ negative
		  ifTrue: [ value negated ]
		  ifFalse: [ value ]
]

{ #category : 'reading' }
YReader >> readRest [
	"Read all the bytes that are left."

	| start |
	start := self advance: self remaining.
	^ bytes copyFrom: start to: position
]

{ #category : 'reading' }
YReader >> readSection [
	"Read a number of bytes, and answer an instance of my class that reads that part."

	| start |
	start := self advance: self readUint.
	^ self class on: bytes from: start to: position
]

{ #category : 'reading' }
YReader >> readString [
	"Read a text and answer its characters."

	^ self readStringAsUnits: false
]

{ #category : 'private' }
YReader >> readStringAsUnits: aBoolean [

	| size start |
	size := self readUint.
	start := self advance: size.
	size = 0 ifTrue: [ ^ '' ].
	(self isAsciiFrom: start) ifTrue: [
			^ (ByteString new: size)
				  replaceFrom: 1
				  to: size
				  with: bytes
				  startingAt: start ].
	^ self decodeUtf8From: start asUnits: aBoolean
]

{ #category : 'reading' }
YReader >> readUint [
	"Read a whole number from 0, seven bits in a byte, the lowest first."

	| byte |
	byte := self readByte.
	byte < 128 ifTrue: [ ^ byte ].
	^ self readUintFrom: byte - 128 shift: 7
]

{ #category : 'private' }
YReader >> readUintFrom: anInteger shift: bits [
	"Read the rest of a number whose lowest bits are known."

	| value shift byte |
	value := anInteger.
	shift := bits.
	[
		shift > 56 ifTrue: [ self fail: 'A number is too large' ].
		byte := self readByte.
		value := value + ((byte bitAnd: 127) bitShift: shift).
		shift := shift + 7.
		byte >= 128 ] whileTrue.
	value > YValue maximumSafeInteger ifTrue: [ self fail: 'A number is too large' ].
	^ value
]

{ #category : 'reading' }
YReader >> readUintSize: count [
	"Read a whole number of count bytes, the highest first."

	| start |
	start := self advance: count.
	^ (start to: position) inject: 0 into: [ :value :index | (value bitShift: 8) + (bytes at: index) ]
]

{ #category : 'reading' }
YReader >> readUnits [
	"Read a text and answer its UTF-16 code units. See YUtf16."

	^ self readStringAsUnits: true
]

{ #category : 'accessing' }
YReader >> remaining [
	"Answer the number of bytes not read yet."

	^ limit - position
]

{ #category : 'initialization' }
YReader >> setBytes: aByteArray from: start to: end [

	bytes := aByteArray.
	position := start - 1.
	limit := end.
	depth := 0
]

{ #category : 'private' }
YReader >> sizeOfUtf8: aByte [
	"Answer how many bytes the character takes that begins with aByte."

	(aByte between: 16rC2 and: 16rDF) ifTrue: [ ^ 2 ].
	(aByte between: 16rE0 and: 16rEF) ifTrue: [ ^ 3 ].
	(aByte between: 16rF0 and: 16rF4) ifTrue: [ ^ 4 ].
	self fail: 'A text is not UTF-8'
]
