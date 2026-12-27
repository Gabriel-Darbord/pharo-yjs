"
I turn a Pharo object into a value that a document can hold, or signal a YValueError when there is none. The answer shares nothing with the object, so a later change of the object does not reach the document.

```smalltalk
YValue from: { #a -> 1 } asDictionary. ""an OrderedDictionary('a'->1)""
```

The rules:
- nil is `null`, and YUndefined default is `undefined`.
- An Integer below 2^53 and a Float are both the one kind of number of JavaScript. A Float without a fraction becomes an Integer, as nobody else can tell them apart. Negative zero stays a Float.
- An Integer from 2^53 on is a BigInt and must fit in 64 bits. YBigInt is for smaller ones.
- A String or a Symbol is a text.
- A ByteArray is a Uint8Array.
- Another sequenceable collection is an array, and is read as an Array.
- A dictionary with strings for keys is an object, and is read as an OrderedDictionary. Its order is the one of JavaScript: first the keys that look like an index, sorted, then the others as they were added.
- The key `__proto__` is refused, because an object of JavaScript loses it. When it comes in an update, it is left out, as Yjs does.
- Everything else is refused: dates, fractions, characters, sets. Store them as a text or a number.

The attributes of a formatted text and the objects embedded in it travel as JSON in version 1 of the format. `jsonFrom:` also refuses what JSON would change: `undefined`, bytes, BigInt, NaN and the infinities. It accepts the key `__proto__`, as JSON keeps it. Only the attributes themselves cannot have that name, see `attributesFrom:`.
"
Class {
	#name : 'YValue',
	#superclass : 'Object',
	#instVars : [
		'depth',
		'isJson'
	],
	#category : 'Yjs-Core-Values',
	#package : 'Yjs-Core',
	#tag : 'Values'
}

{ #category : 'converting' }
YValue class >> attributesFrom: aDictionaryOrNil [
	"Answer the attributes for a piece of a text. Their values travel as JSON, but their names are keys of an object of JavaScript."

	aDictionaryOrNil ifNil: [ ^ nil ].
	aDictionaryOrNil keysDo: [ :each | self checkKey: each ].
	^ self jsonFrom: aDictionaryOrNil
]

{ #category : 'keys' }
YValue class >> checkKey: aString [

	(self losesKey: aString) ifTrue: [ YValueError signal: 'JavaScript loses what a dictionary has at the key ' , aString ]
]

{ #category : 'comparing' }
YValue class >> flatHashOf: aValue [
	"Answer the same number for values that `is:flatSameAs:` finds the same. The elements of a container are only counted when they are containers themselves."

	| hashOf |
	hashOf := [ :each |
		          (each isCollection and: [ each isString not ])
			          ifTrue: [ each size ]
			          ifFalse: [ each hash ] ].
	(aValue isCollection and: [ aValue isString not ]) ifFalse: [ ^ aValue hash ].
	aValue isDictionary ifFalse: [
		^ aValue inject: aValue size into: [ :sum :each | (sum bitXor: (hashOf value: each)) hashMultiply ] ].
	^ aValue associations
		  inject: aValue size
		  into: [ :sum :each | sum bitXor: (each key hash bitXor: (hashOf value: each value)) hashMultiply ]
]

{ #category : 'converting' }
YValue class >> from: anObject [
	"Answer the value for anObject."

	^ anObject acceptYjsVisitor: self new
]

{ #category : 'keys' }
YValue class >> indexOfKey: aString [
	"Answer the number that aString writes when JavaScript takes it for the index of an array, else nil."

	| index |
	(aString size between: 1 and: 10) ifFalse: [ ^ nil ].
	index := 0.
	aString do: [ :character |
			(character asInteger between: 48 and: 57) ifFalse: [ ^ nil ].
			index := index * 10 + character asInteger - 48 ].
	(aString first = $0 and: [ aString size > 1 ]) ifTrue: [ ^ nil ].
	^ index < 16rFFFFFFFF ifTrue: [ index ]
]

{ #category : 'comparing' }
YValue class >> is: aValue flatSameAs: anotherValue [
	"Answer whether the values are the same, or are containers whose elements are the same. Yjs compares the values of attributes this way, only one level deep."

	(self is: aValue sameAs: anotherValue) ifTrue: [ ^ true ].
	(aValue isCollection and: [
		 aValue isString not and: [ aValue class = anotherValue class and: [ aValue size = anotherValue size ] ] ]) ifFalse: [ ^ false ].
	aValue isDictionary ifFalse: [
		^ (1 to: aValue size) allSatisfy: [ :index | self is: (aValue at: index) sameAs: (anotherValue at: index) ] ].
	aValue keysAndValuesDo: [ :key :value |
		(self is: value sameAs: (anotherValue at: key ifAbsent: [ ^ false ])) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'comparing' }
YValue class >> is: aValue sameAs: anotherValue [
	"Answer what `===` answers in JavaScript: texts and numbers are compared by value, containers by identity."

	aValue == anotherValue ifTrue: [ ^ aValue isNumber not or: [ aValue = aValue ] ].
	aValue isString ifTrue: [ ^ anotherValue isString and: [ aValue = anotherValue ] ].
	aValue isCollection ifTrue: [ ^ false ].
	^ anotherValue isCollection not and: [ aValue = anotherValue ]
]

{ #category : 'converting' }
YValue class >> jsonFrom: anObject [
	"Answer the value for anObject, which JSON must be able to hold."

	^ anObject acceptYjsVisitor: self new beJson
]

{ #category : 'converting' }
YValue class >> keyFrom: anObject [
	"Answer the text for the name of something: a key, an attribute, a root. It shares nothing with anObject. Only strings are names."

	anObject isString ifFalse: [ YValueError signal: 'A name must be a string, not ' , anObject printString ].
	^ self from: anObject
]

{ #category : 'keys' }
YValue class >> losesKey: aString [
	"Answer whether an object of JavaScript loses what is stored at this key."

	^ aString = self lostKey
]

{ #category : 'keys' }
YValue class >> lostKey [
	"`__proto__` tells in JavaScript from what an object inherits."

	^ '__proto__'
]

{ #category : 'accessing' }
YValue class >> maximumDepth [
	"How deep values may be nested in each other."

	^ 1000
]

{ #category : 'accessing' }
YValue class >> maximumSafeInteger [
	"The largest integer up to which a number of JavaScript is exact."

	^ 16r1FFFFFFFFFFFFF
]

{ #category : 'converting' }
YValue class >> numberFrom: aFloat [
	"Answer aFloat as an Integer when it has no fraction and is exact, as JavaScript does not tell the two apart."

	aFloat isFinite ifFalse: [ ^ aFloat ].
	aFloat = 0.0 ifTrue: [
			^ aFloat signBit = 1
				  ifTrue: [ aFloat ]
				  ifFalse: [ 0 ] ].
	^ (aFloat abs <= self maximumSafeInteger and: [ aFloat fractionPart isZero ])
		  ifTrue: [ aFloat asInteger ]
		  ifFalse: [ aFloat ]
]

{ #category : 'keys' }
YValue class >> sortKeys: anOrderedDictionary [
	"Answer the dictionary in the order of the properties of a JavaScript object: the keys that are an index first, sorted, then the others as they came."

	| sorted indexes |
	indexes := OrderedCollection new.
	anOrderedDictionary keysDo: [ :key | (self indexOfKey: key) ifNotNil: [ :index | indexes add: index -> key ] ].
	indexes ifEmpty: [ ^ anOrderedDictionary ].
	indexes sort: [ :a :b | a key < b key ].
	sorted := OrderedDictionary new.
	indexes do: [ :each | sorted at: each value put: (anOrderedDictionary at: each value) ].
	anOrderedDictionary keysAndValuesDo: [ :key :value | sorted at: key put: value ].
	^ sorted
]

{ #category : 'printing' }
YValue class >> textOf: aValue [
	"Answer the string that JavaScript makes of a value, which is what stands for it in XML."

	^ String streamContents: [ :stream | YPlainWriter new write: aValue on: stream ]
]

{ #category : 'keys' }
YValue class >> withoutLostKey: aDictionary [
	"Answer what is left of aDictionary in an object of JavaScript."

	^ (aDictionary includesKey: self lostKey)
		  ifTrue: [
				  aDictionary copy
					  removeKey: self lostKey;
					  yourself ]
		  ifFalse: [ aDictionary ]
]

{ #category : 'initialization' }
YValue >> beJson [
	"Refuse what JSON cannot hold."

	isJson := true
]

{ #category : 'initialization' }
YValue >> initialize [

	super initialize.
	depth := 0.
	isJson := false
]

{ #category : 'private' }
YValue >> nest: aBlock [
	"Evaluate aBlock one level deeper."

	| value |
	depth := depth + 1.
	depth > self class maximumDepth ifTrue: [ YValueError signal: 'The value is nested too deep, or holds itself' ].
	value := aBlock value.
	depth := depth - 1.
	^ value
]

{ #category : 'private' }
YValue >> refuse: anObject inJson: aString [

	isJson ifTrue: [ YValueError signal: 'An attribute or an embedded object travels as JSON, which has no place for ' , aString ].
	^ anObject
]

{ #category : 'visiting' }
YValue >> visitArray: aCollection [

	^ self nest: [ aCollection collect: [ :each | each acceptYjsVisitor: self ] as: Array ]
]

{ #category : 'visiting' }
YValue >> visitBigInt: anInteger [

	| value |
	(anInteger between: -16r8000000000000000 and: 16r7FFFFFFFFFFFFFFF) ifFalse: [
		YValueError signal: 'The integer does not fit in 64 bits: ' , anInteger printString ].
	value := anInteger abs <= self class maximumSafeInteger
		         ifTrue: [ YBigInt value: anInteger ]
		         ifFalse: [ anInteger ].
	^ self refuse: value inJson: 'a BigInt'
]

{ #category : 'visiting' }
YValue >> visitBoolean: aBoolean [

	^ aBoolean
]

{ #category : 'visiting' }
YValue >> visitBytes: aByteArray [

	^ self refuse: aByteArray copy inJson: 'bytes'
]

{ #category : 'visiting' }
YValue >> visitDictionary: aDictionary [
	"JSON.parse of JavaScript keeps what it finds at the key `__proto__`."

	| result |
	result := OrderedDictionary new.
	self nest: [
			aDictionary keysAndValuesDo: [ :key :value |
					key isString ifFalse: [ YValueError signal: 'The keys of a dictionary must be strings, not ' , key printString ].
					isJson ifFalse: [ self class checkKey: key ].
					result at: (self visitString: key) put: (value acceptYjsVisitor: self) ] ].
	^ self class sortKeys: result
]

{ #category : 'visiting' }
YValue >> visitFloat: aFloat [

	aFloat isFinite ifTrue: [ ^ self class numberFrom: aFloat ].
	^ self refuse: aFloat inJson: aFloat printString
]

{ #category : 'visiting' }
YValue >> visitInteger: anInteger [

	anInteger abs <= self class maximumSafeInteger ifTrue: [ ^ anInteger ].
	^ self visitBigInt: anInteger
]

{ #category : 'visiting' }
YValue >> visitNil [

	^ nil
]

{ #category : 'visiting' }
YValue >> visitOther: anObject [

	YValueError signal: (String streamContents: [ :stream |
				 stream
					 nextPutAll: 'A document has no place for ';
					 print: anObject;
					 nextPutAll: '. Store it as a text or as a number' ])
]

{ #category : 'visiting' }
YValue >> visitString: aString [
	"Half of a surrogate pair is no text, and becomes U+FFFD as it would when the text is written."

	^ (YUtf16 stringFrom: (YUtf16 unitsFrom: aString asString)) copy
]

{ #category : 'visiting' }
YValue >> visitUndefined: anObject [

	^ self refuse: anObject inJson: 'undefined'
]
