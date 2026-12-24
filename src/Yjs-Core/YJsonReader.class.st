"
I read JSON as `JSON.parse` of JavaScript does. An object is read as an OrderedDictionary, an array as an Array and `null` as nil. I signal a YDecodeError for a text that is not JSON.

```smalltalk
YJsonReader valueFrom: '[1, true, null]'. ""#(1 true nil)""
```
"
Class {
	#name : 'YJsonReader',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'depth'
	],
	#category : 'Yjs-Core-Values',
	#package : 'Yjs-Core',
	#tag : 'Values'
}

{ #category : 'converting' }
YJsonReader class >> valueFrom: aString [
	"Answer the value that the JSON text aString stands for."

	^ (self new setStream: aString readStream) readAll
]

{ #category : 'private' }
YJsonReader >> expect: aString [

	aString do: [ :character | stream next = character ifFalse: [ self fail ] ]
]

{ #category : 'private' }
YJsonReader >> fail [

	YDecodeError signal: 'The JSON text is wrong at character ' , stream position printString
]

{ #category : 'initialization' }
YJsonReader >> initialize [

	super initialize.
	depth := 0
]

{ #category : 'private' }
YJsonReader >> nest: aBlock [

	| value |
	depth := depth + 1.
	depth > YValue maximumDepth ifTrue: [ YLimitError signal: 'The JSON text is nested too deep' ].
	stream next.
	self skipBlanks.
	value := aBlock value.
	depth := depth - 1.
	^ value
]

{ #category : 'private' }
YJsonReader >> numberFrom: aString scale: anInteger negative: aBoolean [
	"Answer the number with the given digits times a power of ten. A number is a Float, rounded once."

	| digits scale magnitude value |
	digits := aString trimLeft: [ :each | each = $0 ].
	scale := anInteger.
	digits size > 800 ifTrue: [ "No more digits are needed to round, only to know that something follows them."
			scale := scale + digits size - 800.
			digits := (digits first: 799) , '1' ].
	magnitude := digits size + scale.
	value := (digits isEmpty or: [ magnitude < -330 ])
		         ifTrue: [ 0.0 ]
		         ifFalse: [
				         magnitude > 310
					         ifTrue: [ Float infinity ]
					         ifFalse: [ (digits asInteger * (10 raisedTo: scale)) asFloat ] ].
	^ YValue numberFrom: (aBoolean
			   ifTrue: [ value negated ]
			   ifFalse: [ value ])
]

{ #category : 'reading' }
YJsonReader >> readAll [

	| value |
	value := self readValue.
	self skipBlanks.
	stream atEnd ifFalse: [ self fail ].
	^ value
]

{ #category : 'reading' }
YJsonReader >> readArray [

	^ Array streamContents: [ :values |
			  (stream peekFor: $]) ifFalse: [
					  [
						  values nextPut: self readValue.
						  self skipBlanks.
						  stream peekFor: $, ] whileTrue.
					  self expect: ']' ] ]
]

{ #category : 'reading' }
YJsonReader >> readDictionary [

	| result |
	result := OrderedDictionary new.
	(stream peekFor: $}) ifTrue: [ ^ result ].
	[
		| key |
		self skipBlanks.
		stream peek = $" ifFalse: [ self fail ].
		key := self readString.
		self skipBlanks.
		self expect: ':'.
		result at: key put: self readValue.
		self skipBlanks.
		stream peekFor: $, ] whileTrue.
	self expect: '}'.
	^ YValue sortKeys: result
]

{ #category : 'private' }
YJsonReader >> readDigits [

	^ String streamContents: [ :digits |
			  [ stream atEnd not and: [ stream peek asInteger between: 48 and: 57 ] ] whileTrue: [ digits nextPut: stream next ].
			  digits position = 0 ifTrue: [ self fail ] ]
]

{ #category : 'private' }
YJsonReader >> readEscape [

	| character index code |
	character := stream next ifNil: [ ^ self fail ].
	character = $u ifFalse: [
			index := '"\/bfnrt' indexOf: character.
			index = 0 ifTrue: [ self fail ].
			^ Character value: (#( 34 92 47 8 12 10 13 9 ) at: index) ].
	code := 0.
	4 timesRepeat: [
		code := code * 16 + ('0123456789abcdef' indexOf: (stream next ifNil: [ self fail ]) asLowercase ifAbsent: [ self fail ]) - 1 ].
	^ Character value: code
]

{ #category : 'reading' }
YJsonReader >> readNumber [

	| negative digits scale exponent |
	negative := stream peekFor: $-.
	digits := self readDigits.
	(digits size > 1 and: [ digits first = $0 ]) ifTrue: [ self fail ].
	scale := 0.
	(stream peekFor: $.) ifTrue: [
			| fraction |
			fraction := self readDigits.
			digits := digits , fraction.
			scale := fraction size negated ].
	((stream peekFor: $e) or: [ stream peekFor: $E ]) ifTrue: [
			| isSmall |
			isSmall := stream peekFor: $-.
			isSmall ifFalse: [ stream peekFor: $+ ].
			exponent := self readDigits asInteger.
			scale := scale + (isSmall
				          ifTrue: [ exponent negated ]
				          ifFalse: [ exponent ]) ].
	^ self numberFrom: digits scale: scale negative: negative
]

{ #category : 'reading' }
YJsonReader >> readString [

	| hasEscapes text character |
	hasEscapes := false.
	stream next.
	text := String streamContents: [ :result |
			        [
				        character := stream next ifNil: [ self fail ].
				        character = $" ] whileFalse: [
					        character asInteger < 32 ifTrue: [ self fail ].
					        character = $\ ifTrue: [
							        hasEscapes := true.
							        character := self readEscape ].
					        result nextPut: character ] ].
	^ hasEscapes
		  ifTrue: [ YUtf16 stringFrom: text ]
		  ifFalse: [ text ]
]

{ #category : 'reading' }
YJsonReader >> readValue [

	| character |
	self skipBlanks.
	character := stream peek ifNil: [ ^ self fail ].
	character = $" ifTrue: [ ^ self readString ].
	character = ${ ifTrue: [ ^ self nest: [ self readDictionary ] ].
	character = $[ ifTrue: [ ^ self nest: [ self readArray ] ].
	character = $t ifTrue: [
			self expect: 'true'.
			^ true ].
	character = $f ifTrue: [
			self expect: 'false'.
			^ false ].
	character = $n ifTrue: [
			self expect: 'null'.
			^ nil ].
	^ self readNumber
]

{ #category : 'initialization' }
YJsonReader >> setStream: aStream [

	stream := aStream
]

{ #category : 'private' }
YJsonReader >> skipBlanks [

	[ stream atEnd not and: [ #( 32 9 10 13 ) includes: stream peek asInteger ] ] whileTrue: [ stream next ]
]
