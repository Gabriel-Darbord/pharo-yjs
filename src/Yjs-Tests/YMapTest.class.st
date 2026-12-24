"
I follow `y-map.tests.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns), and test the messages of Pharo dictionaries.
"
Class {
	#name : 'YMapTest',
	#superclass : 'YTestCase',
	#instVars : [
		'document',
		'map'
	],
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'running' }
YMapTest >> setUp [

	super setUp.
	document := YDocument new.
	map := document getMap: 'map'
]

{ #category : 'tests - several documents' }
YMapTest >> testAllKindsOfValues [

	| maps nested |
	maps := (self groupOf: 3) maps.
	group disconnect: 3.
	maps first
		at: 'null' put: nil;
		at: 'number' put: 1;
		at: 'string' put: 'hello Y';
		at: 'object' put: { ('key' -> { ('key2' -> 'value') } asDictionary) } asDictionary;
		at: 'y-map' put: YMap new;
		at: 'boolean1' put: true;
		at: 'boolean0' put: false.
	nested := (maps first at: 'y-map') at: 'y-array' put: YArray new.
	nested
		addFirst: 0;
		addFirst: -1.
	group
		connectAll;
		flush.
	maps do: [ :each |
			self
				assert: each
				isJson:
				'{"null":null,"number":1,"string":"hello Y","object":{"key":{"key2":"value"}},"y-map":{"y-array":[-1,0]},"boolean1":true,"boolean0":false}'.
			self assert: each size equals: 7 ].
	self assertAllSame
]

{ #category : 'tests - events' }
YMapTest >> testChangedKeys [

	| keys |
	map whenChangedDo: [ :event |
			self assert: event target identicalTo: map.
			keys := event changedKeys asArray sorted ].
	{
		[ map at: 'stuff' put: 4 ].
		[ map at: 'stuff' put: YArray new ].
		[ map at: 'stuff' put: 5 ].
		[ map removeKey: 'stuff' ] } do: [ :each |
			keys := nil.
			each value.
			self assert: keys equals: #( 'stuff' ) ].
	map
		at: 'stuff' put: 4;
		at: 'otherstuff' put: YArray new;
		removeAll.
	self assert: keys equals: #( 'otherstuff' 'stuff' )
]

{ #category : 'tests - one document' }
YMapTest >> testCopy [

	| copy |
	map
		at: 'a' put: 1;
		at: 'b' put: (YArray withAll: #( 2 )).
	copy := map copy.
	self deny: copy isInDocument.
	(document getArray: 'copies') add: copy.
	self assert: copy isJson: '{"a":1,"b":[2]}'
]

{ #category : 'tests - one document' }
YMapTest >> testDictionaryMessages [

	map
		at: 'a' put: 1;
		at: #b put: 2.
	self assert: (map at: 'c' ifAbsent: [ 0 ]) equals: 0.
	self assert: (map at: 'a' ifPresent: [ :value | value + 1 ] ifAbsent: [ 0 ]) equals: 2.
	self assert: (map at: 'c' ifAbsentPut: [ 3 ]) equals: 3.
	map at: 'a' update: [ :value | value + 10 ].
	map at: 'd' update: [ :value | value + 1 ] initial: [ 4 ].
	self assert: map keys asArray equals: #( 'a' 'b' 'c' 'd' ).
	self assert: map values asArray equals: #( 11 2 3 4 ).
	self assert: (map keyAtValue: 3) equals: 'c'.
	self assert: (map includes: 11).
	self assert: (map select: [ :value | value < 4 ]) keys asArray equals: #( 'b' 'c' ).
	self assert: (map collect: [ :value | value * 2 ]) values asArray equals: #( 22 4 6 8 ).
	map keysAndValuesRemove: [ :key :value | value < 4 ].
	self assert: map isJson: '{"a":11,"d":4}'.
	self assert: (map removeKey: 'a') equals: 11.
	self should: [ map removeKey: 'a' ] raise: KeyNotFound.
	self should: [ map at: 1 put: 2 ] raise: YError
]

{ #category : 'tests - one document' }
YMapTest >> testEmpty [

	self assertEmpty: map.
	self assertEmpty: map keys.
	self assertEmpty: map values.
	self assertEmpty: map associations
]

{ #category : 'tests - events' }
YMapTest >> testInsideEvents [

	| maps count target |
	maps := (self groupOf: 4) maps.
	maps second at: 'map' put: YMap new.
	count := 0.
	maps second whenChangedInsideDo: [ :inside |
			inside events do: [ :event |
					count := count + 1.
					self assert: (event changedKeys includes: 'deepmap').
					self assert: event path equals: #( 'map' ).
					target := event target at: 'deepmap' ] ].
	group flush.
	(maps fourth at: 'map') at: 'deepmap' put: YMap new.
	group flush.
	(maps third at: 'map') at: 'deepmap' put: YMap new.
	group flush.
	self assert: count > 0.
	maps allButFirst do: [ :each | self assert: ((each at: 'map') at: 'deepmap') item id equals: target item id ].
	self assertAllSame
]

{ #category : 'tests - events' }
YMapTest >> testKeyChanges [

	| changes |
	map whenChangedDo: [ :event |
			changes := event keys collect: [ :each |
					           {
						           each action.
						           each oldValue } ] ].
	map at: 'a' put: 1.
	self assert: (changes at: 'a') first equals: #add.
	map at: 'a' put: 2.
	self assert: (changes at: 'a') equals: #( update 1 ).
	document transact: [
			map
				at: 'a' put: 3;
				at: 'a' put: 4 ].
	self assert: (changes at: 'a') equals: #( update 2 ).
	document transact: [
			map
				at: 'b' put: 1;
				at: 'b' put: 2 ].
	self assert: (changes at: 'b') first equals: #add.
	document transact: [
			map
				at: 'c' put: 1;
				removeKey: 'c' ].
	self assertEmpty: changes.
	map removeKey: 'a'.
	self assert: (changes at: 'a') equals: #( delete 4 )
]

{ #category : 'tests - events' }
YMapTest >> testKeysAfterTheObserver [
	"An event tells its changes only while the observer runs."

	| event |
	map whenChangedDo: [ :each | event := each ].
	map at: 'a' put: 1.
	self should: [ event keys ] raise: YError
]

{ #category : 'tests - one document' }
YMapTest >> testMapsFromDictionaries [

	| first second third |
	first := YMap withAll: {
			         ('number' -> 1).
			         ('string' -> 'hello') } asDictionary.
	map at: 'm1' put: first.
	self assert: (first at: 'number') equals: 1.
	second := YMap withAll: {
			          ('object' -> { ('x' -> 1) } asDictionary).
			          ('boolean' -> true) } asDictionary.
	map at: 'm2' put: second.
	third := YMap new
		         addAll: first;
		         addAll: second;
		         yourself.
	map at: 'm3' put: third.
	self assert: third isJson: '{"number":1,"string":"hello","object":{"x":1},"boolean":true}'
]

{ #category : 'tests - one document' }
YMapTest >> testNestedTypes [

	| inner |
	inner := map at: 'Map' put: YMap new.
	self assert: (map at: 'Map') identicalTo: inner.
	inner at: 'one' put: 1.
	(map at: 'Array' put: YArray new) addAll: #( 1 2 3 ).
	self assert: map isJson: '{"Map":{"one":1},"Array":[1,2,3]}'
]

{ #category : 'tests - one document' }
YMapTest >> testNilAndUndefined [
	"nil is a value, and not the same as nothing."

	map
		at: 'null' put: nil;
		at: 'undefined' put: YUndefined default.
	self assert: (map includesKey: 'null').
	self assert: (map at: 'null') isNil.
	self assert: (map at: 'undefined') identicalTo: YUndefined default.
	self should: [ map at: 'absent' ] raise: KeyNotFound.
	self assert: ((YDocument fromUpdate: document asUpdate) getMap: 'map') asDictionary equals: map asDictionary
]

{ #category : 'tests - events' }
YMapTest >> testObserverThatFails [
	"The transaction is completed all the same, and the other observers hear of it."

	| updated |
	document whenUpdatedDo: [ :event | updated := true ].
	map whenChangedDo: [ :event | self error: 'Failure' ].
	#( 'y' 'z' ) do: [ :key |
			updated := false.
			self
				should: [ map at: key put: 1 ]
				raise: Error
				whoseDescriptionIncludes: 'Failure'
				description: 'The error of the observer'.
			self assert: updated.
			self assert: (map at: key) equals: 1 ]
]

{ #category : 'tests - events' }
YMapTest >> testPathsOfInsideEvents [

	| paths calls |
	paths := OrderedCollection new.
	calls := 0.
	map whenChangedInsideDo: [ :inside |
			calls := calls + 1.
			inside events do: [ :event | paths add: event path ] ].
	map at: 'map' put: YMap new.
	(map at: 'map') at: 'array' put: YArray new.
	((map at: 'map') at: 'array') add: 'content'.
	self assert: calls equals: 3.
	self assert: paths asArray equals: #( #(  ) #( 'map' ) #( 'map' 'array' ) )
]

{ #category : 'tests - events' }
YMapTest >> testPathsOfSiblings [

	| inner paths calls |
	inner := map at: 'map' put: YMap new.
	inner at: 'text1' put: (YText from: 'initial').
	paths := OrderedCollection new.
	calls := 0.
	map whenChangedInsideDo: [ :inside |
			calls := calls + 1.
			inside events do: [ :event | paths add: event path ] ].
	document transact: [
			(inner at: 'text1') insert: 'post-' at: 1.
			inner at: 'text2' put: (YText from: 'new') ].
	self assert: calls equals: 1.
	self assert: paths asArray equals: #( #( 'map' ) #( 'map' 'text1' ) )
]

{ #category : 'tests - several documents' }
YMapTest >> testRemoveAll [

	| maps |
	maps := (self groupOf: 2) maps.
	maps first
		at: 'stuff' put: 'c0';
		at: 'otherstuff' put: 'c1';
		removeAll.
	self assertAllSame.
	maps do: [ :each | self assertEmpty: each ]
]

{ #category : 'tests - several documents' }
YMapTest >> testRemoveAllWithConflicts [

	| maps |
	maps := (self groupOf: 4) maps.
	maps first at: 'stuff' put: 'c0'.
	maps second
		at: 'stuff' put: 'c1';
		at: 'stuff' put: 'c2'.
	maps third at: 'stuff' put: 'c3'.
	group flush.
	maps withIndexDo: [ :each :index | each at: 'otherstuff' put: 'c' , index printString ].
	maps fourth removeAll.
	self assertAllSame.
	maps do: [ :each | self assertEmpty: each ]
]

{ #category : 'tests - events' }
YMapTest >> testSeveralInsideObservers [
	"Each gets the path from where it observes."

	| b c calls outer inner |
	b := map at: 'b' put: YMap new.
	c := map at: 'c' put: YMap new.
	calls := OrderedCollection new.
	map whenChangedInsideDo: [ :inside |
			calls add: 'inside a'.
			outer := inside events collect: [ :each | each path -> each currentTarget ] ].
	c whenChangedInsideDo: [ :inside |
			calls add: 'inside c'.
			inner := inside events collect: [ :each | each path -> each currentTarget ] ].
	c whenChangedDo: [ :event | calls add: 'c' ].
	document when: YTransactionCleaned do: [ :event | calls add: 'after' ].
	document transact: [
			b at: 'foo' put: 'bar'.
			c at: 'foo' put: 'bar' ].
	self assert: calls asArray equals: #( 'c' 'inside a' 'inside c' 'after' ).
	self assert: outer asArray equals: {
			(#( 'b' ) -> map).
			(#( 'c' ) -> map) }.
	self assert: inner asArray equals: { (#(  ) -> c) }
]

{ #category : 'tests - one document' }
YMapTest >> testSize [

	map
		at: 'stuff' put: 'c0';
		at: 'otherstuff' put: 'c1'.
	self assert: map size equals: 2.
	map removeKey: 'stuff'.
	self assert: map size equals: 1.
	map removeKey: 'otherstuff'.
	self assertEmpty: map
]

{ #category : 'tests - several documents' }
YMapTest >> testStoreAndRemoveAtOnce [

	| maps |
	maps := (self groupOf: 3) maps.
	maps first at: 'stuff' put: 'c0'.
	maps second
		at: 'stuff' put: 'c1';
		removeKey: 'stuff'.
	self assertAllSame.
	maps do: [ :each | self deny: (each includesKey: 'stuff') ]
]

{ #category : 'tests - several documents' }
YMapTest >> testStoreAndRemoveWithConflicts [

	| maps |
	maps := (self groupOf: 4) maps.
	maps withIndexDo: [ :each :index | index < 4 ifTrue: [ each at: 'stuff' put: index ] ].
	group flush.
	maps withIndexDo: [ :each :index | each at: 'stuff' put: 'second' , index printString ].
	maps fourth removeKey: 'stuff'.
	self assertAllSame.
	maps do: [ :each | self deny: (each includesKey: 'stuff') ]
]

{ #category : 'tests - several documents' }
YMapTest >> testThreeStoreAtOnce [

	| maps |
	maps := (self groupOf: 3) maps.
	maps first at: 'stuff' put: 'c0'.
	maps second
		at: 'stuff' put: 'c1';
		at: 'stuff' put: 'c2'.
	maps third at: 'stuff' put: 'c3'.
	self assertAllSame.
	maps do: [ :each | self assert: (each at: 'stuff') equals: 'c3' ]
]

{ #category : 'tests - several documents' }
YMapTest >> testTwoStoreAtOnce [

	| maps |
	maps := (self groupOf: 3) maps.
	maps first at: 'stuff' put: 'c0'.
	maps second at: 'stuff' put: 'c1'.
	self assertAllSame.
	maps do: [ :each | self assert: (each at: 'stuff') equals: 'c1' ]
]

{ #category : 'tests - several documents' }
YMapTest >> testValueArrives [

	| maps |
	maps := (self groupOf: 2) maps.
	maps first
		at: 'stuff' put: 'stuffy';
		at: 'undefined' put: YUndefined default;
		at: 'null' put: nil.
	self assertAllSame.
	self assert: (maps second at: 'stuff') equals: 'stuffy'.
	self assert: (maps second at: 'undefined') identicalTo: YUndefined default.
	self assert: (maps second at: 'null' ifAbsent: [ 0 ]) isNil
]

{ #category : 'tests - events' }
YMapTest >> testValueInTheObserver [

	| maps values |
	maps := (self groupOf: 3) maps.
	values := OrderedCollection new.
	maps first whenChangedDo: [ :event | event changedKeys do: [ :key | values add: (event target at: key) ] ].
	maps first at: 'stuff' put: 2.
	group flush.
	maps second at: 'stuff' put: 3.
	self assertAllSame.
	self assert: values asArray equals: #( 2 3 )
]

{ #category : 'tests' }
YMapTest >> testValueWithoutElements [
	"A strange program can store a formatting mark at a key. JavaScript reads `undefined` there, and so does Pharo."

	| update |
	update := #[ 1 1 7 0 38 1 1 109 1 107 1 98 4 116 114 117 101 0 ].
	#( applyUpdate: applyUpdateV2: )
		with: {
				update.
				(YUpdate version2Of: update) }
		do: [ :selector :bytes |
				| values |
				values := YDocument new
					          clientId: 1;
					          getMap: 'm'.
				values at: 'k' put: 42.
				values document perform: selector with: bytes.
				self assert: (values at: 'k') equals: YUndefined default.
				self assert: values asDictionary associations equals: { ('k' -> YUndefined default) }.
				self
					assert: values document asUpdate
					equals: #[ 2 1 7 0 38 1 1 109 1 107 1 98 4 116 114 117 101 1 1 0 33 1 1 109 1 107 1 1 1 1 0 1 ] ]
]
