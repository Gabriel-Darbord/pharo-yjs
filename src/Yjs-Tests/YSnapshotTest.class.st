"
I follow `snapshot.tests.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YSnapshotTest',
	#superclass : 'YTestCase',
	#instVars : [
		'document'
	],
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'running' }
YSnapshotTest >> setUp [

	super setUp.
	document := YDocument new
		            isCollecting: false;
		            yourself
]

{ #category : 'tests' }
YSnapshotTest >> testArray [

	| list before |
	list := document getArray: 'array'.
	list add: 'hello'.
	before := YSnapshot of: document.
	list add: 'world'.
	self assert: ((before documentFrom: document) getArray: 'array') asArray equals: #( 'hello' ).
	self assert: (list asArrayIn: before) equals: #( 'hello' ).
	self assert: list asArray equals: #( 'hello' 'world' )
]

{ #category : 'tests' }
YSnapshotTest >> testBytes [

	| snapshot |
	(document getText: 'text')
		add: 'hello';
		removeAt: 2.
	snapshot := YSnapshot of: document.
	self assert: (YSnapshot fromBytes: snapshot asBytes) equals: snapshot.
	self assert: (YSnapshot fromBytesV2: snapshot asBytesV2) equals: snapshot
]

{ #category : 'tests' }
YSnapshotTest >> testChangesOfTwoDocuments [

	| lists before |
	lists := (self groupOf: 2) arrays.
	group documents do: [ :each | each isCollecting: false ].
	lists first add: 'user1item1'.
	group flush.
	lists second add: 'user2item1'.
	group flush.
	before := YSnapshot of: (group document: 1).
	lists first add: 'user1item2'.
	group flush.
	lists second add: 'user2item2'.
	group flush.
	group documents do: [ :each |
		self assert: ((before documentFrom: each) getArray: 'array') asArray equals: #( 'user1item1' 'user2item1' ) ]
]

{ #category : 'tests' }
YSnapshotTest >> testContainsUpdate [

	| updates list empty one last |
	document := YDocument new.
	updates := OrderedCollection new.
	document whenUpdatedDo: [ :event | updates add: event update ].
	list := document getArray: ''.
	empty := YSnapshot of: document.
	list add: 1.
	one := YSnapshot of: document.
	list removeAt: 1.
	last := YSnapshot of: document.
	self deny: (empty containsUpdate: updates first).
	self deny: (one containsUpdate: updates second).
	self assert: (one containsUpdate: updates first).
	self assert: (last containsUpdate: updates first).
	self assert: (last containsUpdate: updates second).
	self assert: (last containsUpdateV2: (YUpdate version2Of: updates second))
]

{ #category : 'tests' }
YSnapshotTest >> testContainsUpdateWithMoreDeletions [

	| text remote |
	document := YDocument new.
	text := document getText: 't'.
	text add: 'abcdefghij'.
	text removeFrom: 1 to: 3.
	remote := YDocument fromUpdate: document asUpdate.
	text removeFrom: 1 to: 3.
	self deny: ((YSnapshot of: remote) containsUpdate: document asUpdate)
]

{ #category : 'tests' }
YSnapshotTest >> testDeletedElement [

	| list before |
	list := document getArray: 'array'.
	list addAll: #( 'item1' 'item2' ).
	before := YSnapshot of: document.
	list removeAt: 1.
	self assert: ((before documentFrom: document) getArray: 'array') asArray equals: #( 'item1' 'item2' ).
	self assert: list asArray equals: #( 'item2' )
]

{ #category : 'tests' }
YSnapshotTest >> testDocumentThatCollects [
	"What was deleted is gone, so an older state cannot be shown."

	| before |
	document := YDocument new.
	(document getText: 'text') add: 'hello'.
	before := YSnapshot of: document.
	self should: [ before documentFrom: document ] raise: YError
]

{ #category : 'tests' }
YSnapshotTest >> testElementDeletedBefore [

	| list before |
	list := document getArray: 'array'.
	list add: 'item1'.
	list removeAt: 1.
	before := YSnapshot of: document.
	list addFirst: 'item0'.
	self assertEmpty: ((before documentFrom: document) getArray: 'array') asArray.
	self assert: list asArray equals: #( 'item0' )
]

{ #category : 'tests' }
YSnapshotTest >> testElementDeletedBeforeAmongOthers [

	| list before |
	list := document getArray: 'array'.
	list addAll: #( 'item1' 'item2' 'item3' ).
	list removeAt: 2.
	before := YSnapshot of: document.
	list addFirst: 'item0'.
	self assert: ((before documentFrom: document) getArray: 'array') asArray equals: #( 'item1' 'item3' ).
	self assert: list asArray equals: #( 'item0' 'item1' 'item3' )
]

{ #category : 'tests' }
YSnapshotTest >> testElementToTheLeft [

	| list before |
	list := document getArray: 'array'.
	list add: 'item1'.
	(document getMap: 'map') at: 'test' put: 1.
	list addFirst: 'item0'.
	before := YSnapshot of: document.
	list removeAt: 2.
	self assert: ((before documentFrom: document) getArray: 'array') asArray equals: #( 'item0' 'item1' ).
	self assert: list asArray equals: #( 'item0' )
]

{ #category : 'tests' }
YSnapshotTest >> testEmpty [

	| list before |
	before := YSnapshot of: document.
	before stateVector clockOf: 9999 put: 0.
	list := document getArray: ''.
	list add: 'world'.
	self assertEmpty: ((before documentFrom: document) getArray: '') asArray.
	self assert: list asArray equals: #( 'world' ).
	self assert: (((YSnapshot of: document) documentFrom: document) getArray: '') asArray equals: #( 'world' ).
	self assert: YSnapshot empty equals: (YSnapshot of: YDocument new)
]

{ #category : 'tests' }
YSnapshotTest >> testIncludes [

	| list before |
	list := document getArray: ''.
	list add: YMap new.
	before := YSnapshot of: document.
	list add: YMap new.
	self assert: (before includes: list first item).
	self deny: (before includes: list last item)
]

{ #category : 'tests' }
YSnapshotTest >> testNestedType [

	| list map before |
	list := document getArray: 'array'.
	map := list add: YMap new.
	map at: 'key1' put: 'value1'.
	before := YSnapshot of: document.
	map at: 'key2' put: 'value2'.
	self assert: ((before documentFrom: document) getArray: 'array') isJson: '[{"key1":"value1"}]'.
	self assert: list isJson: '[{"key1":"value1","key2":"value2"}]'
]

{ #category : 'tests' }
YSnapshotTest >> testText [

	| text before |
	text := document getText: ''.
	text add: 'world!'.
	before := YSnapshot of: document.
	text insert: 'hello ' at: 1.
	self assert: ((before documentFrom: document) getText: '') string equals: 'world!'
]

{ #category : 'tests' }
YSnapshotTest >> testXmlAttributes [

	| element first second |
	element := (document getMap: '') at: 'el' put: (YXmlElement named: 'div').
	first := YSnapshot of: document.
	element attributeAt: 'a' put: '1'.
	second := YSnapshot of: document.
	element attributeAt: 'a' put: '2'.
	self assert: element attributes isJson: '{"a":"2"}'.
	self assert: (element attributesIn: second) isJson: '{"a":"1"}'.
	self assert: (element attributesIn: first) isJson: '{}'
]
