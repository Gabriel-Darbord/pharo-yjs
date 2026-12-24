"
I follow `y-xml.tests.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YXmlTest',
	#superclass : 'YTestCase',
	#instVars : [
		'document',
		'fragment'
	],
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'running' }
YXmlTest >> setUp [

	super setUp.
	document := YDocument new.
	fragment := document getXmlFragment: ''
]

{ #category : 'tests' }
YXmlTest >> testAbsentAttribute [

	| element |
	element := (document getMap: 'map') at: 'yxml' put: (YXmlElement named: 'test').
	self assert: (element attributeAt: 'num' ifAbsent: [ #none ]) equals: #none.
	self should: [ element attributeAt: 'num' ] raise: KeyNotFound.
	self assertEmpty: element attributes
]

{ #category : 'tests' }
YXmlTest >> testAttribute [

	| elements |
	elements := (self groupOf: 2) xmlElements.
	elements first attributeAt: 'height' put: '10'.
	self assert: (elements first attributeAt: 'height') equals: '10'.
	group flush.
	self assert: (elements second attributeAt: 'height') equals: '10'.
	elements first removeAttribute: 'height'.
	self deny: (elements first hasAttribute: 'height').
	group flush.
	self deny: (elements second hasAttribute: 'height').
	self assertAllSame
]

{ #category : 'tests' }
YXmlTest >> testAttributeOfText [

	| text changes |
	text := document getXmlText: 'text'.
	text whenChangedDo: [ :event | changes := event keys collect: [ :each | each action ] ].
	text attributeAt: 'test' put: 42.
	self assert: (changes at: 'test') equals: #add.
	self assert: (text attributeAt: 'test') equals: 42.
	self assert: text attributes isJson: '{"test":42}'
]

{ #category : 'tests' }
YXmlTest >> testCopy [

	| copy |
	fragment addAll: {
			(YXmlText from: 'text').
			(YXmlElement named: 'p').
			(YXmlElement named: 'p') }.
	copy := fragment copy.
	(document getArray: 'copyarr') add: copy.
	self assert: copy size equals: 3.
	self assert: copy string equals: 'text<p></p><p></p>'.
	self assert: copy string equals: fragment string
]

{ #category : 'tests' }
YXmlTest >> testEvents [

	| elements events |
	elements := (self groupOf: 2) xmlElements.
	events := OrderedCollection new.
	elements do: [ :each |
			each whenChangedDo: [ :event |
					events add: {
							(event changedKeys includes: 'key').
							event isListChanged } ] ].
	{
		([ elements first attributeAt: 'key' put: 'value' ] -> #( true false )).
		([ elements first removeAttribute: 'key' ] -> #( true false )).
		([ elements first add: (YXmlText from: 'some text') ] -> #( false true )).
		([ elements first removeAt: 1 ] -> #( false true )) } do: [ :step |
			events removeAll.
			step key value.
			group flush.
			self assert: events asArray equals: {
					step value.
					step value } ].
	self assertAllSame
]

{ #category : 'tests' }
YXmlTest >> testFormat [

	| text json |
	text := document getXmlText: 'text'.
	json := '[{"insert":"A","attributes":{"em":{},"strong":{}}},{"insert":"B","attributes":{"em":{}}},{"insert":"C","attributes":{"em":{},"strong":{}}}]'.
	text applyDelta: (YDelta fromJsonValue: (YJsonReader valueFrom: json)).
	self assert: text asDelta isDelta: json
]

{ #category : 'tests' }
YXmlTest >> testHook [

	| hook copy |
	hook := YXmlHook named: 'widget'.
	fragment add: hook.
	hook at: 'state' put: 'open'.
	copy := (YDocument fromUpdate: document asUpdate) getXmlFragment: ''.
	self assert: copy first hookName equals: 'widget'.
	self assert: (copy first at: 'state') equals: 'open'
]

{ #category : 'tests' }
YXmlTest >> testInsertAfter [

	| first second third deepFirst deepSecond |
	first := YXmlText new.
	second := YXmlElement named: 'p'.
	third := YXmlElement named: 'p'.
	deepFirst := YXmlElement named: 'span'.
	deepSecond := YXmlText new.
	second insertAll: { deepFirst } after: nil.
	second add: deepSecond after: deepFirst.
	fragment
		insertAll: {
				first.
				second }
		after: nil.
	fragment add: third after: second.
	self assert: fragment asArray equals: {
			first.
			second.
			third }.
	self assert: second asArray equals: {
			deepFirst.
			deepSecond }.
	self should: [ (YXmlElement named: 'p') insertAll: { YXmlText new } after: deepFirst ] raise: NotFound
]

{ #category : 'tests' }
YXmlTest >> testRootElement [

	| element children |
	element := document getXmlElement: 'element'.
	children := {
		            (YXmlText from: 'text1').
		            (YXmlText from: 'text2') }.
	element addAll: children.
	self assert: element asArray equals: children
]

{ #category : 'tests' }
YXmlTest >> testSearch [

	| first second |
	first := YXmlElement named: 'p'.
	second := YXmlElement named: 'p'.
	first addAll: {
			(YXmlText from: 'init').
			(YXmlText from: 'text') }.
	fragment addAll: {
			first.
			second.
			(YXmlElement named: 'img') }.
	self assert: (fragment elementsNamed: 'P') equals: {
			first.
			second }.
	self assert: (fragment firstElementNamed: 'p') identicalTo: first.
	self assertEmpty: (fragment elementsNamed: 'table')
]

{ #category : 'tests' }
YXmlTest >> testSiblings [

	| first second |
	first := YXmlText new.
	second := YXmlElement named: 'p'.
	fragment addAll: {
			first.
			second }.
	self assert: first nextSibling identicalTo: second.
	self assert: second previousSibling identicalTo: first.
	self assert: second nextSibling isNil.
	self assert: first parent identicalTo: fragment.
	self assert: fragment parent isNil.
	self assert: fragment firstChild identicalTo: first
]

{ #category : 'tests' }
YXmlTest >> testText [
	"Attributes are sorted by name, and nothing is escaped, as Yjs does."

	| paragraph text |
	paragraph := YXmlElement named: 'Paragraph'.
	paragraph
		attributeAt: 'b' put: '2';
		attributeAt: 'a' put: 1.
	text := YXmlText from: 'one two'.
	paragraph add: text.
	fragment add: paragraph.
	text format: { ('strong' -> { ('class' -> 'x') } asDictionary) } asDictionary from: 5 to: 7.
	self assert: fragment string equals: '<paragraph a="1" b="2">one <strong class="x">two</strong></paragraph>'
]
