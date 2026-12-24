"
I translate between the characters of Pharo and the code units of JavaScript.

A JavaScript text is a sequence of UTF-16 code units. A character above U+FFFF, such as an emoji, takes two of them: a high and a low surrogate. The format of Yjs counts those units, so the inside of this library does too. There, a text is a String whose characters are units. I make such a string from an ordinary one and back, and I translate positions.

A string without such characters is its own translation, and I answer the same object.

```smalltalk
(YUtf16 unitsFrom: 'a' , (Character value: 16r1F600) asString) size. ""3""
YUtf16 stringFrom: (YUtf16 unitsFrom: 'abc'). ""'abc'""
```
"
Class {
	#name : 'YUtf16',
	#superclass : 'Object',
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'counting' }
YUtf16 class >> charactersIn: units [
	"Answer the number of characters of units. A pair counts once."

	^ units size - (self pairsIn: units upTo: units size)
]

{ #category : 'converting' }
YUtf16 class >> codeOfHigh: high low: low [
	"Answer the code of the character that the two units stand for."

	^ (high - 16rD7C0 bitShift: 10) + (low - 16rDC00)
]

{ #category : 'testing' }
YUtf16 class >> hasPairs: units [
	"Answer whether units may hold a character that takes two of them."

	| first |
	first := self indexOfFirstBeyond: 16rD7FF in: units.
	first = 0 ifTrue: [ ^ false ].
	first to: units size do: [ :index | (self isSurrogate: (units basicAt: index)) ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'converting' }
YUtf16 class >> indexOfFirstBeyond: aCode in: aString [
	"Answer the index of the first character of aString whose code is above aCode, or 0."

	aString isWideString ifFalse: [ ^ 0 ].
	1 to: aString size do: [ :index | (aString basicAt: index) > aCode ifTrue: [ ^ index ] ].
	^ 0
]

{ #category : 'comparing' }
YUtf16 class >> is: aString before: anotherString [
	"Answer whether JavaScript sorts aString before anotherString. It compares units, so an emoji stands before U+FFFD, whose code is smaller."

	| units others |
	units := self unitsFrom: aString.
	others := self unitsFrom: anotherString.
	1 to: (units size min: others size) do: [ :index |
	(units at: index) = (others at: index) ifFalse: [ ^ (units at: index) < (others at: index) ] ].
	^ units size < others size
]

{ #category : 'testing' }
YUtf16 class >> isHigh: aCode [
	"Answer whether aCode is the first half of a pair."

	^ aCode between: 16rD800 and: 16rDBFF
]

{ #category : 'testing' }
YUtf16 class >> isLow: aCode [
	"Answer whether aCode is the second half of a pair."

	^ aCode between: 16rDC00 and: 16rDFFF
]

{ #category : 'testing' }
YUtf16 class >> isSurrogate: aCode [

	^ aCode between: 16rD800 and: 16rDFFF
]

{ #category : 'counting' }
YUtf16 class >> pairsIn: units upTo: size [
	"Answer the number of whole pairs in the first size units."

	| pairs index |
	pairs := 0.
	index := self indexOfFirstBeyond: 16rD7FF in: units.
	index = 0 ifTrue: [ ^ 0 ].
	[ index < size ] whileTrue: [
			((self isHigh: (units at: index) asInteger) and: [ self isLow: (units at: index + 1) asInteger ]) ifTrue: [
					pairs := pairs + 1.
					index := index + 1 ].
			index := index + 1 ].
	^ pairs
]

{ #category : 'converting' }
YUtf16 class >> putPair: aCode on: aStream [
	"Write the two units of a character above U+FFFF."

	aStream
		nextPut: (Character value: 16rD7C0 + (aCode bitShift: -10));
		nextPut: (Character value: 16rDC00 + (aCode bitAnd: 16r3FF))
]

{ #category : 'converting' }
YUtf16 class >> repairEndsOf: units [
	"A cut may have gone through a pair. Half of one is no text, so U+FFFD takes its place."

	units isWideString ifFalse: [ ^ units ].
	units ifEmpty: [ ^ units ].
	(self isLow: units first asInteger) ifTrue: [ units at: 1 put: (Character value: self replacementCode) ].
	(self isHigh: units last asInteger) ifTrue: [ units at: units size put: (Character value: self replacementCode) ].
	^ units
]

{ #category : 'accessing' }
YUtf16 class >> replacementCode [
	"The code of the character that stands for one that cannot be shown."

	^ 16rFFFD
]

{ #category : 'converting' }
YUtf16 class >> stringFrom: units [
	"Answer the text of units. Half of a pair on its own stays as it is."

	(self hasPairs: units) ifFalse: [ ^ units ].
	^ WideString new: units size streamContents: [ :stream |
			  | index code |
			  index := 1.
			  [ index <= units size ] whileTrue: [
					  code := (units at: index) asInteger.
					  ((self isHigh: code) and: [ index < units size and: [ self isLow: (units at: index + 1) asInteger ] ]) ifTrue: [
							  index := index + 1.
							  code := self codeOfHigh: code low: (units at: index) asInteger ].
					  stream nextPut: (Character value: code).
					  index := index + 1 ] ]
]

{ #category : 'counting' }
YUtf16 class >> unitsFor: count charactersIn: units [
	"Answer how many units the first count characters of units take."

	| index |
	(self indexOfFirstBeyond: 16rD7FF in: units) = 0 ifTrue: [ ^ count ].
	index := 0.
	count timesRepeat: [
			index := index + 1.
			((self isHigh: (units at: index) asInteger) and: [ index < units size and: [ self isLow: (units at: index + 1) asInteger ] ])
				ifTrue: [ index := index + 1 ] ].
	^ index
]

{ #category : 'converting' }
YUtf16 class >> unitsFrom: aString [
	"Answer aString as code units. Half of a pair on its own is no text: U+FFFD takes its place, as it would when the text is written."

	| first |
	first := self indexOfFirstBeyond: 16rD7FF in: aString.
	first = 0 ifTrue: [ ^ aString ].
	^ WideString streamContents: [ :stream |
			  | index code |
			  stream next: first - 1 putAll: aString.
			  index := first.
			  [ index <= aString size ] whileTrue: [
					  code := (aString at: index) asInteger.
					  code > 16rFFFF
						  ifTrue: [ self putPair: code on: stream ]
						  ifFalse: [
								  ((self isHigh: code) and: [ index < aString size and: [ self isLow: (aString at: index + 1) asInteger ] ])
									  ifTrue: [
											  stream
												  nextPut: (aString at: index);
												  nextPut: (aString at: index + 1).
											  index := index + 1 ]
									  ifFalse: [
											  stream nextPut: (Character value: ((self isSurrogate: code)
														    ifTrue: [ self replacementCode ]
														    ifFalse: [ code ])) ] ].
					  index := index + 1 ] ]
]
