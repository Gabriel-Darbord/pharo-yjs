"
I follow `y-array.tests.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns), and test the messages of Pharo collections.
"
Class {
	#name : 'YArrayTest',
	#superclass : 'YTestCase',
	#instVars : [
		'document',
		'list'
	],
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'running' }
YArrayTest >> setUp [

	super setUp.
	document := YDocument new.
	list := document getArray: 'array'
]

{ #category : 'tests - several documents' }
YArrayTest >> testBooleans [

	| lists |
	lists := (self groupOf: 2) arrays.
	lists first addAll: #( 1 true false ).
	self assert: lists first isJson: '[1,true,false]'.
	self assertAllSame.
	self assert: lists second isJson: '[1,true,false]'
]

{ #category : 'tests - one document' }
YArrayTest >> testChangingMessages [

	list
		add: 1;
		addLast: 2;
		addFirst: 0;
		add: 5 beforeIndex: 2;
		add: 6 afterIndex: 2;
		addAllFirst: #( 8 9 ).
	self assert: list asArray equals: #( 8 9 0 5 6 1 2 ).
	self assert: list removeFirst equals: 8.
	self assert: list removeLast equals: 2.
	self assert: (list removeFirst: 2) equals: #( 9 0 ).
	self assert: (list removeLast: 1) equals: #( 1 ).
	self assert: (list remove: 5) equals: 5.
	self should: [ list remove: 5 ] raise: NotFound.
	list at: 1 put: 7.
	self assert: list asArray equals: #( 7 ).
	list removeAll.
	self assertEmpty: list
]

{ #category : 'tests - one document' }
YArrayTest >> testCollectionMessages [

	list addAll: #( 3 1 2 ).
	self assert: (list collect: [ :each | each * 2 ] as: Array) equals: #( 6 2 4 ).
	self assert: (list select: [ :each | each > 1 ]) asArray equals: #( 3 2 ).
	self assert: (list inject: 0 into: [ :sum :each | sum + each ]) equals: 6.
	self assert: list sorted equals: #( 1 2 3 ).
	self assert: (list detect: [ :each | each < 3 ]) equals: 1.
	self assert: (list includes: 2).
	self assert: (list indexOf: 2) equals: 3.
	self assert: (list indexOf: 9 ifAbsent: [ 0 ]) equals: 0.
	self assert: list reversed asArray equals: #( 2 1 3 ).
	self assert: list , #( 4 ) equals: #( 3 1 2 4 ).
	self assert: (list with: #( 1 2 3 ) collect: [ :a :b | a * b ]) equals: #( 3 2 6 ).
	self assert: (list joinUsing: ', ') equals: '3, 1, 2'.
	self assert: list max equals: 3
]

{ #category : 'tests - one document' }
YArrayTest >> testCopy [

	| copy |
	list
		add: 1;
		add: (YArray withAll: #( 2 3 )).
	copy := list copy.
	self deny: copy isInDocument.
	(document getArray: 'copies') add: copy.
	self assert: copy isJson: '[1,[2,3]]'.
	self deny: copy second identicalTo: list second
]

{ #category : 'tests - one document' }
YArrayTest >> testCopyFromTo [

	list addAll: #( 1 2 3 ).
	self assert: (list copyFrom: 1 to: 3) equals: #( 1 2 3 ).
	self assert: list allButFirst equals: #( 2 3 ).
	self assert: list allButLast equals: #( 1 2 ).
	list addFirst: 0.
	self assert: (list first: 2) equals: #( 0 1 ).
	self assert: (list last: 2) equals: #( 2 3 )
]

{ #category : 'tests - events' }
YArrayTest >> testDelta [

	| nested added deleted delta |
	list whenChangedDo: [ :event |
			added := event added size.
			deleted := event deleted size.
			delta := event delta ].
	nested := YArray new.
	list addAll: {
			nested.
			4.
			'dtrn' }.
	self assert: added equals: 2.
	self assert: deleted equals: 0.
	self assert: (delta asJsonValue first at: 'insert') first identicalTo: nested.
	self assert: delta isDelta: '[{"insert":[[],4,"dtrn"]}]'.
	list removeFrom: 1 to: 2.
	self assert: added equals: 0.
	self assert: deleted equals: 2.
	self assert: delta isDelta: '[{"delete":2}]'.
	list add: 0.1.
	self assert: added equals: 1.
	self assert: delta isDelta: '[{"retain":1},{"insert":[0.1]}]'
]

{ #category : 'tests - one document' }
YArrayTest >> testEnumerationOfTypes [

	1 to: 10 do: [ :each | (list add: YMap new) at: 'value' put: each ].
	list withIndexDo: [ :each :index | self assert: (each at: 'value') equals: index ]
]

{ #category : 'tests - one document' }
YArrayTest >> testErrorWithinATransaction [

	#( 'ellipse4' 'ellipse3' 'ellipse2' ) do: [ :each | list add: each ].
	document transact: [
			document transact: [
					self should: [ list add: 'rectangle2' beforeIndex: 5 ] raise: SubscriptOutOfBounds.
					list add: 'rectangle2' beforeIndex: 4 ].
			document transact: [ list removeAt: 4 ] ].
	self assert: list asArray equals: #( 'ellipse4' 'ellipse3' 'ellipse2' )
]

{ #category : 'tests - events' }
YArrayTest >> testEventForEachChange [

	| events |
	events := OrderedCollection new.
	list whenChangedDo: [ :event | events add: event ].
	list addAll: #( 0 1 2 ).
	list removeAt: 1.
	list removeFrom: 1 to: 2.
	list add: YArray new.
	list removeAt: 1.
	list addAll: {
			'hi'.
			YMap new }.
	self assert: events size equals: 6.
	events do: [ :each | self assert: each target identicalTo: list ]
]

{ #category : 'tests - several documents' }
YArrayTest >> testGarbageArrivesLate [

	| lists |
	lists := (self groupOf: 3) arrays.
	lists first addAll: #( 'x' 'y' 'z' ).
	group
		flush;
		disconnect: 1.
	lists first removeAll.
	self assertAllSame.
	self assertEmpty: lists third
]

{ #category : 'tests - several documents' }
YArrayTest >> testInsertAndRemoveAtOnce [

	| lists |
	lists := (self groupOf: 3) arrays.
	lists first addAll: #( 'x' 'y' 'z' ).
	group flush.
	lists first add: 0 beforeIndex: 2.
	lists second
		removeAt: 1;
		removeAt: 2.
	lists third add: 2 beforeIndex: 2.
	self assertAllSame.
	self assert: lists first asArray equals: #( 0 2 'y' )
]

{ #category : 'tests - several documents' }
YArrayTest >> testInsertWhileDisconnected [

	| lists |
	lists := (self groupOf: 3) arrays.
	lists first addAll: #( 'x' 'y' ).
	group
		flush;
		disconnect: 2;
		disconnect: 3.
	lists first add: 'user0' beforeIndex: 2.
	lists second add: 'user1' beforeIndex: 2.
	lists third add: 'user2' beforeIndex: 2.
	group flush.
	self assert: lists first asArray equals: #( 'x' 'user0' 'y' ).
	self assert: lists second asArray equals: #( 'x' 'user1' 'y' ).
	self assertAllSame.
	self assert: lists third asArray equals: #( 'x' 'user0' 'user1' 'user2' 'y' )
]

{ #category : 'tests - events' }
YArrayTest >> testInsideEventsFromTheOutside [

	| paths |
	list whenChangedInsideDo: [ :event | paths := event events collect: [ :each | each path size ] ].
	list add: YMap new.
	document transact: [
			list first at: 'a' put: 'a'.
			list addFirst: 0 ].
	self assert: paths asArray equals: #( 0 1 )
]

{ #category : 'tests' }
YArrayTest >> testNestedThingTwice [
	"The same holds for what is inside of a type that comes into the document, at any depth."

	{
		YMap new.
		YDocument new } do: [ :inner |
			| outer deep array |
			outer := YMap new.
			outer at: 'inner' put: inner.
			deep := YArray with: outer.
			deep add: inner.
			array := YDocument new getArray: 'array'.
			{
				{
					outer.
					inner }.
				{
					inner.
					outer }.
				{ deep } } do: [ :each | self should: [ array addAll: each ] raise: YError ].
			self assertEmpty: array document stateVector clients.
			array add: outer.
			self assert: (YDocument fromUpdate: array document asUpdate) asUpdate equals: array document asUpdate ]
]

{ #category : 'tests - events' }
YArrayTest >> testNoEventOfATypeAddedInTheSameTransaction [

	document transact: [
			| map |
			map := YMap new.
			map whenChangedDo: [ :event | self fail: 'the map is new' ].
			list add: map.
			map at: 'tst' put: 42 ].
	self assert: list isJson: '[{"tst":42}]'
]

{ #category : 'tests - one document' }
YArrayTest >> testNothingIsAddedWhenOneValueIsBad [

	self
		should: [
				list addAll: {
						1.
						2.
						Date today } ]
		raise: YValueError.
	self assertEmpty: list
]

{ #category : 'tests - events' }
YArrayTest >> testObserverThatChangesTheList [

	| seen |
	seen := OrderedCollection new.
	list whenChangedDo: [ :event |
			list size = 1
				ifTrue: [
						list add: 1.
						seen add: 0 ]
				ifFalse: [ seen add: 1 ] ].
	list add: 0.
	self assert: seen asArray equals: #( 0 1 ).
	self assert: list asArray equals: #( 0 1 )
]

{ #category : 'tests - events' }
YArrayTest >> testPathOfInsideEvent [

	| map path inner |
	map := document getMap: ''.
	map at: 'my-array' put: YArray new.
	inner := YMap new.
	(map at: 'my-array') addAll: {
			'a'.
			'b'.
			'c'.
			inner }.
	map whenChangedInsideDo: [ :event | path := event events first path ].
	inner at: 'hello' put: 'world'.
	self assert: path equals: #( 'my-array' 4 )
]

{ #category : 'tests - events' }
YArrayTest >> testRemoteEvent [

	| lists target origin |
	lists := (self groupOf: 3) arrays.
	lists first whenChangedDo: [ :event |
			target := event target.
			origin := event origin ].
	lists second add: 'stuff'.
	group flush.
	self assert: target identicalTo: lists first.
	self assert: origin identicalTo: group
]

{ #category : 'tests - several documents' }
YArrayTest >> testRemoveAllWhileDisconnected [

	| lists |
	lists := (self groupOf: 2) arrays.
	lists first addAll: #( 'x' 'y' 'z' ).
	group
		flush;
		disconnect: 1.
	lists second removeFrom: 1 to: 3.
	self assertAllSame.
	self assertEmpty: lists first
]

{ #category : 'tests - one document' }
YArrayTest >> testRemoveNothing [

	list removeFrom: 1 to: 0.
	self should: [ list removeAt: 1 ] raise: SubscriptOutOfBounds.
	list add: 'A'.
	list removeFrom: 2 to: 1.
	self assert: list asArray equals: #( 'A' )
]

{ #category : 'tests - several documents' }
YArrayTest >> testRemoveWhileDisconnected [

	| lists |
	lists := (self groupOf: 2) arrays.
	lists first addAll: #( 'x' 'y' ).
	group
		flush;
		disconnect: 2.
	lists second removeAt: 2.
	lists first removeFrom: 1 to: 2.
	self assertAllSame.
	self assertEmpty: lists second
]

{ #category : 'tests - one document' }
YArrayTest >> testRemoveWhileEnumerating [

	list addAll: (1 to: 10).
	list removeAllSuchThat: [ :each | each even ].
	self assert: list asArray equals: #( 1 3 5 7 9 )
]

{ #category : 'tests' }
YArrayTest >> testSameThingTwice [
	"A shared type or a document stands in one place only. When it is given twice, nothing is added."

	{
		YMap new.
		YDocument new } do: [ :each |
			| array |
			array := YDocument new getArray: 'array'.
			self
				should: [
						array addAll: {
								1.
								each.
								each } ]
				raise: YError.
			self assertEmpty: array ]
]

{ #category : 'tests - one document' }
YArrayTest >> testSizeWithinATransaction [

	list
		addAll: #( 0 1 2 3 );
		removeAt: 1;
		insertAll: #( 0 ) at: 1.
	document transact: [
			#( 2 3 ) do: [ :each |
					list removeAt: each.
					self assert: list size equals: list asArray size.
					list add: each beforeIndex: each.
					self assert: list size equals: list asArray size ] ].
	self assert: list asArray equals: #( 0 2 3 3 )
]

{ #category : 'tests - events' }
YArrayTest >> testStopTelling [

	| count |
	count := 0.
	list whenChangedDo: [ :event | count := count + 1 ] for: self.
	list add: 1.
	list stopTelling: self.
	list add: 2.
	self assert: count equals: 1
]

{ #category : 'tests - several documents' }
YArrayTest >> testThreeInsertAtOnce [

	(self groupOf: 3) arrays withIndexDo: [ :each :index | each add: index ].
	self assertAllSame.
	self assert: group arrays first asArray equals: #( 1 2 3 )
]

{ #category : 'tests - one document' }
YArrayTest >> testTypeCannotBeAddedTwice [

	| map |
	map := list add: YMap new.
	self should: [ list add: map ] raise: YError.
	self
		should: [
				list addAll: {
						1.
						2.
						map } ]
		raise: YError.
	self assert: list size equals: 1
]

{ #category : 'tests' }
YArrayTest >> testTypeInItself [

	| array type |
	array := YDocument new getArray: 'array'.
	type := YArray new.
	type add: (YArray with: type).
	self should: [ array add: type ] raise: YError.
	self assertEmpty: array
]

{ #category : 'tests - one document' }
YArrayTest >> testUpdate [

	list add: 'hi'.
	self assert: ((YDocument fromUpdate: document asUpdate) getArray: 'array') asArray equals: #( 'hi' )
]

{ #category : 'tests - one document' }
YArrayTest >> testValuesAreCopies [
	"What the caller does with the value later does not reach the document."

	| value |
	value := { 1. 2. 3 }.
	list add: value.
	value at: 1 put: 42.
	self assert: list first equals: #( 1 2 3 )
]

{ #category : 'tests - one document' }
YArrayTest >> testWithAll [

	| nested |
	nested := YArray withAll: #( 0 1 2 ).
	self assert: nested asArray equals: #( 0 1 2 ).
	(document getMap: 'root') at: 'array' put: nested.
	self assert: nested asArray equals: #( 0 1 2 )
]
