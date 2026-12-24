"
I follow `undo-redo.tests.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUndoManagerTest',
	#superclass : 'YTestCase',
	#instVars : [
		'document'
	],
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'accessing' }
YUndoManagerTest >> bold [

	^ { ('bold' -> true) } asDictionary
]

{ #category : 'running' }
YUndoManagerTest >> setUp [

	super setUp.
	document := YDocument new
]

{ #category : 'accessing' }
YUndoManagerTest >> stepwise: aType [
	"Answer a manager for which each transaction is a step."

	^ (YUndoManager on: aType)
		  captureTimeout: 0;
		  yourself
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testAddToScope [

	| list text manager |
	text := document getText: 'text'.
	list := document getArray: 'list'.
	manager := YUndoManager on: text.
	list add: 1.
	self deny: manager canUndo.
	manager addToScope: list.
	list add: 2.
	manager undo.
	self assert: list asArray equals: #( 1 )
]

{ #category : 'tests - array and XML' }
YUndoManagerTest >> testArray [

	| arrays mine manager map |
	arrays := (self groupOf: 3) arrays.
	mine := arrays first.
	manager := YUndoManager on: mine.
	mine addAll: #( 1 2 3 ).
	arrays second addAll: #( 4 5 6 ).
	group flush.
	self assert: mine asArray equals: #( 1 2 3 4 5 6 ).
	manager undo.
	self assert: mine asArray equals: #( 4 5 6 ).
	manager redo.
	self assert: mine asArray equals: #( 1 2 3 4 5 6 ).
	group flush.
	arrays second removeAt: 1.
	group flush.
	manager undo.
	self assert: mine asArray equals: #( 4 5 6 ).
	manager redo.
	self assert: mine asArray equals: #( 2 3 4 5 6 ).
	mine removeFrom: 1 to: 5.
	map := mine add: YMap new.
	manager stopCapturing.
	map at: 'a' put: 1.
	manager undo.
	self assert: mine isJson: '[{}]'.
	manager undo.
	self assert: mine asArray equals: #( 2 3 4 5 6 ).
	manager redo.
	self assert: mine isJson: '[{}]'.
	manager redo.
	self assert: mine isJson: '[{"a":1}]'.
	group flush.
	arrays second first at: 'b' put: 2.
	group flush.
	self assert: mine isJson: '[{"a":1,"b":2}]'.
	manager undo.
	self assert: mine isJson: '[{"b":2}]'.
	manager undo.
	self assert: mine asArray equals: #( 2 3 4 5 6 ).
	manager redo.
	self assert: mine isJson: '[{"b":2}]'.
	manager redo.
	self assert: mine isJson: '[{"a":1,"b":2}]'.
	self assertAllSame
]

{ #category : 'tests - array and XML' }
YUndoManagerTest >> testAttributesOfRemovedText [

	| root button manager remote |
	root := document getXmlText: 'sharedRoot'.
	button := YXmlText from: 'Click me'.
	button
		attributeAt: 'type' put: 'button';
		attributeAt: 'test' put: true.
	root insert: button at: 1.
	manager := YUndoManager on: root.
	button attributeAt: 'type' put: 'paragraph'.
	root removeAt: 1.
	manager undo.
	remote := YDocument fromUpdateV2: document asUpdateV2.
	{
		root.
		(remote getXmlText: 'sharedRoot') } do: [ :each |
			self assert: each first attributes isJson: '{"type":"button","test":true}'.
			self assert: each first string equals: 'Click me' ]
]

{ #category : 'tests - array and XML' }
YUndoManagerTest >> testChangeAndRemoveInOneStep [
	"Issue 447 of Yjs."

	| fragment manager |
	fragment := document getXmlFragment: ''.
	manager := YUndoManager on: fragment.
	manager trackedOrigins
		removeAll;
		add: #undoable.
	fragment add: ((YXmlElement named: 'test')
			 attributeAt: 'a' put: '1';
			 attributeAt: 'b' put: '2';
			 yourself).
	document
		transact: [
				fragment first attributeAt: 'b' put: '3'.
				fragment removeAt: 1 ]
		origin: #undoable.
	self assertEmpty: fragment.
	manager undo.
	self assert: fragment string equals: '<test a="1" b="2"></test>'
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testClear [

	| text manager |
	text := document getText: ''.
	manager := YUndoManager on: text.
	text add: 'abc'.
	manager undo.
	self assert: manager canRedo.
	manager clearRedoSteps.
	self deny: manager canRedo.
	text add: 'def'.
	manager clear.
	self deny: manager canUndo
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testCurrentStep [

	| text manager seen |
	text := document getText: 'text'.
	manager := YUndoManager on: text.
	seen := OrderedCollection new.
	manager when: YUndoStepAdded do: [ :event | event step meta at: 'str' put: '42' ].
	text whenChangedDo: [ :event |
			event origin == manager ifTrue: [
					seen add: {
							manager isUndoing.
							manager isRedoing.
							(manager currentStep meta at: 'str') } ] ].
	text add: 'abc'.
	manager
		undo;
		redo.
	self assert: seen asArray equals: #( #( true false '42' ) #( false true '42' ) ).
	self assert: manager currentStep isNil
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testDeleteFilter [

	| list manager |
	list := document getArray: ''.
	manager := YUndoManager on: list.
	manager deleteFilter: [ :item | item content type isNotNil and: [ item content type isEmpty ] ].
	list addAll: {
			(YMap withAll: { ('hi' -> 1) } asDictionary).
			YMap new }.
	manager undo.
	self assert: list size equals: 1.
	self assert: list first keys asArray equals: #( 'hi' )
]

{ #category : 'tests - array and XML' }
YUndoManagerTest >> testDocumentInside [

	| fragment manager |
	fragment := document getXmlFragment: ''.
	manager := YUndoManager on: fragment.
	fragment add: YDocument new.
	manager undo.
	self assertEmpty: fragment.
	manager redo.
	self assert: fragment size equals: 1
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testEvents [

	| text manager count received |
	text := document getText: ''.
	manager := YUndoManager on: text.
	count := 0.
	manager when: YUndoStepAdded do: [ :event |
			self assert: (event changedTypes includes: text).
			event step meta at: 'test' put: count.
			count := count + 1 ].
	manager when: YUndoStepDone do: [ :event |
			self assert: (event changedTypes includes: text).
			received := event step meta at: 'test' ].
	text add: 'abc'.
	manager undo.
	self assert: received equals: 0.
	manager redo.
	self assert: received equals: 1
]

{ #category : 'tests - text' }
YUndoManagerTest >> testFormatThatDoesNotMerge [

	| copy |
	document isCollecting: false.
	(document getXmlText: 'text')
		insert: ' After' at: 1 attributes: {
				('type' -> 'text').
				('italic' -> true) } asDictionary;
		insert: 'Test' at: 1 attributes: { ('type' -> 'text') } asDictionary;
		insert: 'Merge ' at: 1 attributes: {
				('type' -> 'text').
				('bold' -> true) } asDictionary.
	copy := YDocument new
		        isCollecting: false;
		        yourself.
	copy applyUpdate: document asUpdate.
	{
		document.
		copy } do: [ :each |
			| text |
			text := each getXmlText: 'text'.
			text format: { ('bold' -> nil) } asDictionary from: 1 to: 6.
			text format: { ('type' -> 'text') } asDictionary from: 7 to: 10.
			self
				assert: text asDelta
				isDelta:
				'[{"insert":"Merge Test","attributes":{"type":"text"}},{"insert":" After","attributes":{"type":"text","italic":true}}]' ]
]

{ #category : 'tests - map' }
YUndoManagerTest >> testIgnoringRemoteChanges [

	| maps manager |
	maps := (self groupOf: 2) maps.
	manager := YUndoManager on: maps first.
	manager ignoresRemoteKeyChanges: true.
	1 to: 4 do: [ :each |
			(maps at: 2 - (each \\ 2)) at: 'x' put: each.
			group flush ].
	manager undo.
	self assertAllSame.
	maps do: [ :each | self assert: (each at: 'x') equals: 2 ]
]

{ #category : 'tests - map' }
YUndoManagerTest >> testMap [

	| maps mine manager nested |
	maps := (self groupOf: 2) maps.
	mine := maps first.
	mine at: 'a' put: 0.
	manager := YUndoManager on: mine.
	mine at: 'a' put: 1.
	manager undo.
	self assert: (mine at: 'a') equals: 0.
	manager redo.
	self assert: (mine at: 'a') equals: 1.
	nested := mine at: 'a' put: YMap new.
	nested at: 'x' put: 42.
	manager undo.
	self assert: (mine at: 'a') equals: 1.
	manager redo.
	self assert: mine isJson: '{"a":{"x":42}}'.
	group flush.
	maps second at: 'a' put: 44.
	group flush.
	manager undo.
	self assert: (mine at: 'a') equals: 44.
	manager redo.
	self assert: (mine at: 'a') equals: 44.
	mine at: 'b' put: 'initial'.
	manager stopCapturing.
	mine
		at: 'b' put: 'val1';
		at: 'b' put: 'val2'.
	manager stopCapturing.
	manager undo.
	self assert: (mine at: 'b') equals: 'initial'
]

{ #category : 'tests - map' }
YUndoManagerTest >> testNestedMaps [
	"Issues 317 and 343 of Yjs."

	| design manager text |
	document isCollecting: false.
	design := document getMap: ''.
	manager := self stepwise: design.
	text := YMap new.
	document transact: [
			text at: 'blocks' put: (self textBlock: '1').
			design at: 'text' put: text ].
	#( '2' '3' '4' ) do: [ :each | text at: 'blocks' put: (self textBlock: each) ].
	self assert: design isJson: '{"text":{"blocks":{"text":"4"}}}'.
	#( '3' '2' '1' ) do: [ :each |
			manager undo.
			self assert: (((design at: 'text') at: 'blocks') at: 'text') equals: each ].
	manager undo.
	self assertEmpty: design.
	#( '1' '2' '3' '4' ) do: [ :each |
			manager redo.
			self assert: (((design at: 'text') at: 'blocks') at: 'text') equals: each ]
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testOriginOfAClass [

	| text manager |
	text := document getText: ''.
	manager := YUndoManager on: text.
	manager trackedOrigins
		removeAll;
		add: SmallInteger.
	document transact: [ text add: 'abc' ] origin: 42.
	document transact: [ text add: 'def' ] origin: 'another'.
	manager undo.
	self assert: text string equals: 'def'
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testOriginsThatAreEqual [
	"Strings and numbers are the same origin when they are equal. Two other objects are two users, even when they hold the same."

	| text manager mine |
	text := document getText: ''.
	mine := { ('name' -> 'Ada') } asDictionary.
	manager := YUndoManager on: text.
	manager trackedOrigins
		add: mine;
		add: 'editor'.
	document transact: [ text add: 'mine ' ] origin: mine.
	document transact: [ text add: 'theirs ' ] origin: mine copy.
	document transact: [ text add: 'editor' ] origin: 'editor' copy.
	manager undo.
	self assert: text string equals: 'theirs '
]

{ #category : 'tests - map' }
YUndoManagerTest >> testRedoSeveralTimes [

	| root manager point |
	root := document getMap: ''.
	manager := YUndoManager on: root.
	point := YMap withAll: {
			         ('x' -> 0).
			         ('y' -> 0) } asDictionary.
	root at: 'a' put: point.
	#( 100 200 300 ) do: [ :each |
			manager stopCapturing.
			point
				at: 'x' put: each;
				at: 'y' put: each ].
	#( 200 100 0 ) do: [ :each |
			manager undo.
			self assert: point asDictionary asArray equals: {
					each.
					each } ].
	manager undo.
	self deny: (root includesKey: 'a').
	#( 0 100 200 300 ) do: [ :each |
			manager redo.
			self assert: (root at: 'a') asDictionary asArray equals: {
					each.
					each } ]
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testRefuseUpdate [
	"A server takes back what an update did to a type that nobody may change."

	| restricted updates |
	updates := #( 1 2 ) collect: [ :each |
			           | other |
			           other := YDocument new.
			           each = 1 ifTrue: [ (other getArray: 'restricted') add: each ].
			           (other getArray: 'public') add: each.
			           other asUpdate ].
	restricted := document getArray: 'restricted'.
	updates do: [ :each |
			| manager |
			manager := YUndoManager on: restricted.
			manager trackedOrigins add: 'remote change'.
			document applyUpdate: each origin: 'remote change'.
			[ manager canUndo ] whileTrue: [ manager undo ].
			manager release ].
	self assertEmpty: restricted.
	self assert: (document getArray: 'public') size equals: 2
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testReleasedManager [

	| text manager |
	text := document getText: ''.
	manager := YUndoManager on: text.
	manager release.
	text add: 'abc'.
	self deny: manager canUndo
]

{ #category : 'tests - text' }
YUndoManagerTest >> testRemovedFormat [

	| texts manager |
	texts := (self groupOf: 2) texts.
	texts first add: 'Attack ships on fire off the shoulder of Orion.'.
	group flush.
	manager := self stepwise: texts first.
	texts first format: self bold from: 14 to: 20.
	group flush.
	texts first format: { ('bold' -> nil) } asDictionary from: 17 to: 20.
	group flush.
	manager undo.
	self assertAllSame.
	texts do: [ :each |
			self
				assert: each asDelta
				isDelta:
				'[{"insert":"Attack ships "},{"insert":"on fire","attributes":{"bold":true}},{"insert":" off the shoulder of Orion."}]' ]
]

{ #category : 'tests - map' }
YUndoManagerTest >> testRemovedKeys [

	| map manager |
	map := document getMap: ''.
	manager := self stepwise: map.
	#( 'a' 'b' 'c' ) do: [ :each |
			map at: 'a' put: each.
			map removeKey: 'a' ].
	map at: 'a' put: 'd'.
	#( nil 'c' nil 'b' nil 'a' ) do: [ :each |
			manager undo.
			self assert: (map at: 'a' ifAbsent: [ nil ]) equals: each ]
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testRestoredTextInAnotherOrder [
	"Yjs does the same: an undo that brings back a text together with its place can put a piece between the wrong neighbours, when a part of the text had been restored before. The copies then have it in another order, although their state vectors are equal. See docs/convergence.md."

	| map manager copy |
	map := document getMap: 'map'.
	copy := YDocument new getMap: 'map'.
	document whenUpdatedDo: [ :event | copy document applyUpdate: event update ].
	manager := self stepwise: map.
	map at: 'text' put: (YText with: 'abc').
	(map at: 'text') removeFrom: 2 to: 3.
	manager undo.
	(map at: 'text') insert: 'X' at: 3.
	map removeKey: 'text'.
	manager undo.
	self assert: (map at: 'text') string equals: 'abXc'.
	self assert: (copy at: 'text') string equals: 'acbX'.
	self assert: copy document stateVector equals: document stateVector.
	map at: 'text' put: (map at: 'text') copy.
	self assert: (copy at: 'text') string equals: 'abXc'
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testScope [

	| list first second one both |
	list := document getArray: ''.
	first := list add: YText new.
	second := list add: YText new.
	one := YUndoManager on: first.
	both := YUndoManager onAll: {
			        first.
			        second }.
	second add: 'abc'.
	self deny: one canUndo.
	self assert: both undoSteps size equals: 1.
	one undo.
	self assert: second string equals: 'abc'.
	both undo.
	self assert: second string equals: ''
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testStopCapturing [

	| list manager |
	list := document getArray: ''.
	manager := YUndoManager on: list.
	manager captureTimeout: SmallInteger maxVal.
	list addAll: #( 1 2 3 ).
	manager stopCapturing.
	list addAll: #( 4 5 6 ).
	manager undo.
	self assert: list asArray equals: #( 1 2 3 )
]

{ #category : 'tests - text' }
YUndoManagerTest >> testText [

	| texts mine manager |
	texts := (self groupOf: 3) texts.
	mine := texts first.
	manager := YUndoManager on: mine.
	mine
		insert: 'test' at: 1;
		removeFrom: 1 to: 4.
	manager undo.
	self assert: mine string equals: ''.
	mine insert: 'a' at: 1.
	manager stopCapturing.
	mine removeAt: 1.
	manager stopCapturing.
	manager undo.
	self assert: mine string equals: 'a'.
	manager undo.
	self assert: mine string equals: ''.
	mine insert: 'abc' at: 1.
	texts second insert: 'xyz' at: 1.
	group flush.
	manager undo.
	self assert: mine string equals: 'xyz'.
	manager redo.
	self assert: mine string equals: 'abcxyz'.
	group flush.
	texts second removeAt: 1.
	group flush.
	manager undo.
	self assert: mine string equals: 'xyz'.
	manager redo.
	self assert: mine string equals: 'bcxyz'.
	mine format: self bold from: 2 to: 4.
	self assert: mine asDelta isDelta: '[{"insert":"b"},{"insert":"cxy","attributes":{"bold":true}},{"insert":"z"}]'.
	manager undo.
	self assert: mine asDelta isDelta: '[{"insert":"bcxyz"}]'.
	manager redo.
	self assert: mine asDelta isDelta: '[{"insert":"b"},{"insert":"cxy","attributes":{"bold":true}},{"insert":"z"}]'.
	self assertAllSame
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testTimeout [

	| list manager time |
	list := document getArray: ''.
	manager := YUndoManager on: list.
	time := 0.
	manager
		clock: [ time ];
		captureTimeout: 500.
	#( 100 499 500 1100 ) do: [ :each |
			time := each.
			list add: each ].
	self assert: manager undoSteps size equals: 2.
	manager undo.
	self assert: list asArray equals: #( 100 499 500 )
]

{ #category : 'tests' }
YUndoManagerTest >> testTrialDocumentIsNotSmaller [
	"An undo leaves marks that no update has. A copy without them joins more."

	| map manager |
	map := document getMap: 'map'.
	manager := YUndoManager on: map.
	manager captureTimeout: 0.
	10 timesRepeat: [
			map
				at: 'k' put: 'aaaa';
				removeKey: 'k'.
			manager undo ].
	self assert: (YDocument fromUpdate: document asUpdate) asUpdate size < document asUpdate size.
	self assert: (YTrialDocument of: document) asUpdate size equals: document asUpdate size.
	manager release.
	self assert: (YTrialDocument of: document) asUpdate equals: document asUpdate
]

{ #category : 'tests - text' }
YUndoManagerTest >> testTypeInsideOfText [

	| text manager nested |
	text := document getText: ''.
	manager := YUndoManager on: text.
	nested := YText from: 'initial text'.
	text insert: nested at: 1 attributes: self bold.
	manager stopCapturing.
	nested removeFrom: 1 to: nested size.
	nested insert: 'other text' at: 1.
	manager undo.
	self assert: nested string equals: 'initial text'.
	manager undo.
	self assertEmpty: text
]

{ #category : 'tests - text' }
YUndoManagerTest >> testUndoTwice [

	| text manager |
	text := document getText: ''.
	text add: '1221'.
	manager := YUndoManager on: text.
	text
		insert: '3' at: 3;
		insert: '3' at: 4.
	manager
		undo;
		undo.
	text insert: '3' at: 3.
	self assert: text string equals: '12321'
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testUndoUntilSomethingChanges [
	"The first step to undo has nothing left to do, because the other one removed its map."

	| arrays first second managers |
	arrays := (self groupOf: 2) arrays.
	first := YMap withAll: { ('hello' -> 'world') } asDictionary.
	second := YMap withAll: { ('key' -> 'value') } asDictionary.
	arrays first
		add: first;
		add: second.
	group flush.
	managers := arrays collect: [ :each | YUndoManager on: each ].
	second at: 'key' put: 'value modified'.
	managers first stopCapturing.
	first at: 'hello' put: 'world modified'.
	group flush.
	arrays second removeAt: 1.
	group flush.
	managers second undo.
	group flush.
	managers first undo.
	self assert: (second at: 'key') equals: 'value'
]

{ #category : 'tests - scope and steps' }
YUndoManagerTest >> testWholeDocument [

	| manager |
	manager := YUndoManager on: document.
	(document getArray: 'list') add: 1.
	manager undo.
	self assertEmpty: (document getArray: 'list')
]

{ #category : 'tests - array and XML' }
YUndoManagerTest >> testXml [

	| root manager child text |
	root := document getXmlFragment: ''.
	manager := YUndoManager on: root.
	child := root add: (YXmlElement named: 'p').
	text := child add: (YXmlText from: 'content').
	self assert: root string equals: '<p>content</p>'.
	manager stopCapturing.
	text format: { ('bold' -> Dictionary new) } asDictionary from: 4 to: 7.
	self assert: root string equals: '<p>con<bold>tent</bold></p>'.
	manager undo.
	self assert: root string equals: '<p>content</p>'.
	manager redo.
	self assert: root string equals: '<p>con<bold>tent</bold></p>'.
	root removeAt: 1.
	self assertEmpty: root.
	manager undo.
	self assert: root string equals: '<p>con<bold>tent</bold></p>'
]

{ #category : 'tests - array and XML' }
YUndoManagerTest >> testXmlAttributes [
	"Issue 304 of Yjs."

	| fragment manager |
	fragment := document getXmlFragment: 't'.
	manager := self stepwise: fragment.
	document transact: [
			fragment add: ((YXmlElement named: 'test-node')
					 attributeAt: 'a' put: '100';
					 attributeAt: 'b' put: '0';
					 yourself) ].
	fragment first attributeAt: 'a' put: '200'.
	document transact: [
			fragment first
				attributeAt: 'a' put: '180';
				attributeAt: 'b' put: '50' ].
	manager
		undo;
		undo;
		undo;
		redo;
		redo;
		redo.
	self assert: fragment string equals: '<test-node a="180" b="50"></test-node>'
]

{ #category : 'accessing' }
YUndoManagerTest >> textBlock: aString [
	"Answer a map with a text that stands in no list."

	^ YMap withAll: { ('text' -> aString) } asDictionary
]
