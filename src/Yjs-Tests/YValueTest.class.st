"
I test how the values of JavaScript and those of Pharo become each other, and that they come back as the same bytes.
"
Class {
	#name : 'YValueTest',
	#superclass : 'YTestCase',
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'asserting' }
YValueTest >> assert: anObject isReadAs: anotherObject [
	"Store anObject in a map and a list, in both versions of the format. Read it, and write it again as the same bytes."

	| document |
	document := YDocument new.
	(document getMap: 'map') at: 'key' put: anObject.
	(document getArray: 'list') add: anObject.
	{
		(YDocument fromUpdate: document asUpdate).
		(YDocument fromUpdateV2: document asUpdateV2) } do: [ :copy |
			| read |
			read := (copy getMap: 'map') at: 'key'.
			self assert: read class equals: anotherObject class.
			self assert: read printString equals: anotherObject printString.
			self assert: (copy getArray: 'list') first printString equals: anotherObject printString.
			self assert: copy asUpdate equals: document asUpdate.
			self assert: copy asUpdateV2 equals: document asUpdateV2 ]
]

{ #category : 'asserting' }
YValueTest >> kindOf: aValue [
	"Answer the number that tells the kind of a value in the bytes."

	^ (YWriter streamContents: [ :writer | writer writeAny: aValue ]) first
]

{ #category : 'tests' }
YValueTest >> testFlatHash [
	"Values that are the same for an attribute have the same hash. The order of the keys does not matter."

	| list |
	list := #( 1 2 ).
	{
		(1 -> 1.0).
		('red' -> 'red' copy).
		(nil -> nil).
		(#( 1 'a' ) -> #( 1.0 'a' )).
		({ list } -> { list }).
		({
			 ('href' -> 'a').
			 ('title' -> list) } asDictionary -> {
			 ('title' -> list).
			 ('href' -> 'a') } asDictionary) } do: [ :each |
			self assert: (YValue is: each key flatSameAs: each value).
			self assert: (YValue flatHashOf: each key) equals: (YValue flatHashOf: each value) ].
	self deny: (YValue flatHashOf: { ('href' -> 'a') } asDictionary) equals: (YValue flatHashOf: { ('href' -> 'b') } asDictionary)
]

{ #category : 'tests' }
YValueTest >> testJson [
	"What travels as JSON must survive it."

	self assert: (YValue jsonFrom: { ('a' -> #( 1 nil )) } asDictionary) isJson: '{"a":[1,null]}'.
	{
		YUndefined default.
		#[ 1 ].
		Float nan.
		Float infinity.
		(2 ** 60) } do: [ :each | self should: [ YValue jsonFrom: { ('a' -> each) } asDictionary ] raise: YValueError ]
]

{ #category : 'tests' }
YValueTest >> testJsonText [

	self
		assert: (YJsonWriter stringFrom: {
					 1.5.
					 1.0e21.
					 1.0e-7.
					 ('"\' , String lf) })
		equals: '[1.5,1e+21,1e-7,"\"\\\n"]'.
	self
		assert: (YJsonReader valueFrom: ' { "a" : [ 1e2 , "\u00e9\ud83d\ude00" ] } ')
		isJson: '{"a":[100,"' , (String with: (Character value: 16rE9) with: (Character value: 16r1F600)) , '"]}'.
	#( '' '{' '[1,]' '01' 'nul' '"a' '1 2' ) do: [ :each | self should: [ YJsonReader valueFrom: each ] raise: YError ]
]

{ #category : 'tests' }
YValueTest >> testKeptValues [

	{
		nil.
		true.
		false.
		0.
		1.
		-1.
		63.
		64.
		-64.
		2147483647.
		-2147483648.
		2147483648.
		YValue maximumSafeInteger.
		YValue maximumSafeInteger negated.
		0.1.
		1.5.
		-1.0e-300.
		Float infinity.
		Float infinity negated.
		Float negativeZero.
		YUndefined default.
		''.
		'text'.
		#[  ].
		#[ 0 255 ].
		#(  ).
		#( 1 'two' #( nil ) ) } do: [ :each | self assert: each isReadAs: each ].
	self assert: (YValue from: Float nan) isNaN
]

{ #category : 'tests' }
YValueTest >> testKeyThatJavaScriptLoses [
	"`__proto__` is no property of an object. JavaScript reads the other keys, but keeps this one when it comes in JSON."

	| document update kept |
	self should: [ YValue from: { ('__proto__' -> 1) } asDictionary ] raise: YValueError.
	self should: [ YValue attributesFrom: { ('__proto__' -> 1) } asDictionary ] raise: YValueError.
	self
		assert: (YValue attributesFrom: { ('a' -> { ('__proto__' -> 1) } asDictionary) } asDictionary)
		isJson: '{"a":{"__proto__":1}}'.
	update := #[ 1 1 1 0 40 1 1 109 1 107 1 118 3 1 97 125 1 9 95 95 112 114 111 116 111 95 95 118 1 1 120 125 2 1 98 125 3 0 ].
	kept := #[ 1 1 1 0 40 1 1 109 1 107 1 118 2 1 97 125 1 1 98 125 3 0 ].
	document := YDocument fromUpdate: update.
	self assert: ((document getMap: 'm') at: 'k') isJson: '{"a":1,"b":3}'.
	self assert: document asUpdate equals: kept.
	self assert: ((YJsonReader valueFrom: '{"__proto__":1}') includesKey: '__proto__')
]

{ #category : 'tests' }
YValueTest >> testLargestNumber [
	"From 2^53 on an integer is a BigInt, below it is a number."

	self assert: (self kindOf: 2 ** 53 - 1) equals: 123.
	self assert: (self kindOf: 2 ** 53) equals: 122.
	self assert: (self kindOf: 1 - (2 ** 53)) equals: 123.
	self assert: (self kindOf: (2 ** 53) negated) equals: 122
]

{ #category : 'tests' }
YValueTest >> testNumbers [
	"JavaScript has one kind of number. A float that is a whole number comes back as an integer, and one that no float can hold is a BigInt."

	self assert: 2.0 isReadAs: 2.
	self assert: 1.0e10 isReadAs: 10000000000.
	self assert: 2 ** 60 isReadAs: 2 ** 60.
	self should: [ YValue from: 2 ** 64 ] raise: YValueError.
	self should: [ YValue from: 1 / 3 ] raise: YValueError.
	self should: [ YValue from: 0.1s2 ] raise: YValueError
]

{ #category : 'tests' }
YValueTest >> testOrderOfKeys [
	"JavaScript sorts the keys that look like an index, and keeps the order of the others."

	| dictionary |
	dictionary := OrderedDictionary new.
	#( 'b' '10' 'a' '2' '01' ) do: [ :each | dictionary at: each put: 1 ].
	self assert: (YValue from: dictionary) keys asArray equals: #( '2' '10' 'b' 'a' '01' )
]

{ #category : 'tests' }
YValueTest >> testRefusedValues [

	{
		Date today.
		DateAndTime now.
		Time now.
		$a.
		Set new.
		Object new.
		(1 @ 2).
		[ ].
		{ (1 -> 2) } asDictionary.
		#( 1 $a ) } do: [ :each | self should: [ YValue from: each ] raise: YValueError ]
]

{ #category : 'tests' }
YValueTest >> testStringsAreCopies [

	| string document |
	string := 'abc' copy.
	document := YDocument new.
	(document getArray: 'list')
		add: string;
		add: #symbol.
	string at: 1 put: $x.
	self assert: (document getArray: 'list') asArray equals: #( 'abc' 'symbol' )
]

{ #category : 'tests' }
YValueTest >> testStringsOfAllPlanes [

	{
		'é'.
		(String with: (Character value: 16r20AC)).
		(String with: (Character value: 16r1F600)).
		(String with: (Character value: 0) with: $a) } do: [ :each | self assert: each isReadAs: each ]
]

{ #category : 'tests' }
YValueTest >> testValueThatContainsItself [

	| list |
	list := Array new: 1.
	list at: 1 put: list.
	self should: [ YValue from: list ] raise: YError
]
