"
I write a value as JSON, character for character as `JSON.stringify` of JavaScript does. The format of Yjs holds such texts, so another way to write the same number would give other bytes.

```smalltalk
YJsonWriter stringFrom: { 1.5. nil. 1.0e21. 'a""b' }. ""'[1.5,null,1e+21,""""a\""""b""""]'""
```
"
Class {
	#name : 'YJsonWriter',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'Yjs-Core-Values',
	#package : 'Yjs-Core',
	#tag : 'Values'
}

{ #category : 'converting' }
YJsonWriter class >> stringFrom: aValue [
	"Answer aValue as JSON."

	^ String streamContents: [ :stream | self new write: aValue on: stream ]
]

{ #category : 'visiting' }
YJsonWriter >> visitArray: anArray [

	stream nextPut: $[.
	anArray do: [ :each | each acceptYjsVisitor: self ] separatedBy: [ stream nextPut: $, ].
	stream nextPut: $]
]

{ #category : 'visiting' }
YJsonWriter >> visitBigInt: anInteger [

	YValueError signal: 'JSON has no place for a BigInt'
]

{ #category : 'visiting' }
YJsonWriter >> visitBoolean: aBoolean [

	stream print: aBoolean
]

{ #category : 'visiting' }
YJsonWriter >> visitBytes: aByteArray [
	"JavaScript writes a Uint8Array as an object with a key for each byte."

	stream nextPut: ${.
	aByteArray withIndexDo: [ :byte :index |
			index > 1 ifTrue: [ stream nextPut: $, ].
			stream
				nextPut: $";
				print: index - 1;
				nextPutAll: '":';
				print: byte ].
	stream nextPut: $}
]

{ #category : 'visiting' }
YJsonWriter >> visitDictionary: aDictionary [

	| isFirst |
	isFirst := true.
	stream nextPut: ${.
	aDictionary keysAndValuesDo: [ :key :value |
			value == YUndefined default ifFalse: [
					isFirst ifFalse: [ stream nextPut: $, ].
					isFirst := false.
					self visitString: key.
					stream nextPut: $:.
					value acceptYjsVisitor: self ] ].
	stream nextPut: $}
]

{ #category : 'visiting' }
YJsonWriter >> visitFloat: aFloat [

	aFloat isFinite ifFalse: [ ^ self visitNil ].
	aFloat = 0.0 ifTrue: [ ^ stream nextPut: $0 ].
	aFloat < 0.0 ifTrue: [ stream nextPut: $- ].
	self writePositive: aFloat abs
]

{ #category : 'visiting' }
YJsonWriter >> visitInteger: anInteger [

	anInteger abs > YValue maximumSafeInteger ifTrue: [ ^ self visitBigInt: anInteger ].
	anInteger printOn: stream
]

{ #category : 'visiting' }
YJsonWriter >> visitNil [

	stream nextPutAll: 'null'
]

{ #category : 'visiting' }
YJsonWriter >> visitOther: anObject [

	YValueError signal: 'JSON has no place for ' , anObject printString
]

{ #category : 'visiting' }
YJsonWriter >> visitString: aString [

	stream nextPut: $".
	aString do: [ :character | self writeCharacter: character ].
	stream nextPut: $"
]

{ #category : 'visiting' }
YJsonWriter >> visitUndefined: anObject [
	"In an array `undefined` becomes `null`. An object leaves it out, see visitDictionary:."

	stream nextPutAll: 'null'
]

{ #category : 'writing' }
YJsonWriter >> write: aValue on: aStream [

	stream := aStream.
	aValue acceptYjsVisitor: self
]

{ #category : 'private' }
YJsonWriter >> writeCharacter: aCharacter [

	| code |
	code := aCharacter asInteger.
	(code < 32 or: [ code = 34 or: [ code = 92 or: [ YUtf16 isSurrogate: code ] ] ]) ifFalse: [ ^ stream nextPut: aCharacter ].
	stream nextPut: $\.
	(#( 8 9 10 12 13 34 92 ) indexOf: code) in: [ :index | index > 0 ifTrue: [ ^ stream nextPut: ('btnfr"\' at: index) ] ].
	stream
		nextPut: $u;
		nextPutAll: (code printStringBase: 16 length: 4 padded: true) asLowercase
]

{ #category : 'private' }
YJsonWriter >> writeDigits: digits point: point [
	"Write a number whose first `point` digits stand before the decimal point."

	(point between: digits size and: 21) ifTrue: [
			stream nextPutAll: digits.
			^ point - digits size timesRepeat: [ stream nextPut: $0 ] ].
	(point between: 1 and: 21) ifTrue: [
			^ stream
				  nextPutAll: (digits first: point);
				  nextPut: $.;
				  nextPutAll: (digits allButFirst: point) ].
	(point between: -5 and: 0) ifTrue: [
			stream nextPutAll: '0.'.
			point negated timesRepeat: [ stream nextPut: $0 ].
			^ stream nextPutAll: digits ].
	stream nextPut: digits first.
	digits size > 1 ifTrue: [
			stream
				nextPut: $.;
				nextPutAll: digits allButFirst ].
	stream
		nextPut: $e;
		nextPut: (point > 0
				 ifTrue: [ $+ ]
				 ifFalse: [ $- ]);
		print: (point - 1) abs
]

{ #category : 'private' }
YJsonWriter >> writePositive: aFloat [
	"Write the shortest digits that stand for aFloat, laid out as the standard of JavaScript says: an exponent only from 1e21 up and below 1e-6."

	| printed mantissa digits point |
	printed := aFloat printString.
	mantissa := printed copyUpTo: $e.
	point := (mantissa indexOf: $.) - 1.
	digits := mantissa copyWithout: $..
	(printed includes: $e) ifTrue: [ point := point + (printed copyAfter: $e) asInteger ].
	[ digits size > 1 and: [ digits first = $0 ] ] whileTrue: [
			digits := digits allButFirst.
			point := point - 1 ].
	[ digits size > 1 and: [ digits last = $0 ] ] whileTrue: [ digits := digits allButLast ].
	self writeDigits: digits point: point
]
