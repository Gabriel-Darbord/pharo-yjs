"
I look at what the inspector shows for a document, without a window.

"
Class {
	#name : 'YToolsTest',
	#superclass : 'TestCase',
	#instVars : [
		'document'
	],
	#category : 'Yjs-Tools-Tests-Tests',
	#package : 'Yjs-Tools-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
YToolsTest >> linesOf: aCollection [

	^ aCollection
		  collect: [ :each |
				  {
					  each name.
					  each kind.
					  each text } ]
		  as: Array
]

{ #category : 'private' }
YToolsTest >> pane: aSelector of: anObject [

	^ anObject perform: aSelector with: (SpPresenterBuilder new
			   application: SpApplication new;
			   yourself)
]

{ #category : 'running' }
YToolsTest >> setUp [

	super setUp.
	document := YDocument new.
	(document getText: 'text')
		add: 'Hello';
		format: { ('bold' -> true) } asDictionary from: 1 to: 2.
	(document getMap: 'map')
		at: 'list' put: (YArray withAll: #( 1 2 ));
		at: 'number' put: 3.
	(document getXmlFragment: 'xml') add: (YXmlElement named: 'p')
]

{ #category : 'tests' }
YToolsTest >> testChildren [

	| tree map |
	tree := self pane: #inspectionTypes: of: document.
	map := tree children value: tree roots second.
	self assert: (map collect: [ :each | each name ]) equals: #( 'list' 'number' ).
	self assert: (self linesOf: (tree children value: map first)) equals: #( #( 1 '' '1' ) #( 2 '' '2' ) ).
	self assertEmpty: (tree children value: map second)
]

{ #category : 'tests' }
YToolsTest >> testHistory [

	| history presenter |
	history := YHistory of: document.
	(document getMap: 'map') at: 'number' put: 4.
	(document getMap: 'map') at: 'number' put: 5.
	presenter := self pane: #inspectionChanges: of: history.
	self assert: presenter table items size equals: 2.
	self assert: (presenter text text includesSubstring: '"number":5').
	presenter table selectIndex: 1.
	self assert: (presenter text text includesSubstring: '"number":4')
]

{ #category : 'tests' }
YToolsTest >> testStructs [

	| table |
	table := self pane: #inspectionStructs: of: document.
	table items do: [ :each | self assert: each client equals: document clientId ].
	table items do: [ :each | table columns do: [ :column | self assert: (column evaluation value: each) isString ] ]
]

{ #category : 'tests' }
YToolsTest >> testText [

	| text |
	text := document getText: 'text'.
	self assert: (self pane: #inspectionText: of: text) text equals: 'Hello'.
	self
		assert: ((self pane: #inspectionFormatting: of: text) items collect: [ :each | each content ] as: Array)
		equals: #( 'He' 'llo' )
]

{ #category : 'tests' }
YToolsTest >> testTypes [

	| tree |
	tree := self pane: #inspectionTypes: of: document.
	self
		assert: (self linesOf: tree roots)
		equals: #( #( 'text' #YText 'a YText(''Hello'')' ) #( 'map' #YMap 'a YMap(''list''->a YArray(1 2) ''number''->3)' )
			   #( 'xml' #YXmlFragment 'a YXmlFragment(''<p></p>'')' ) )
]

{ #category : 'tests' }
YToolsTest >> testUnnamedRoot [
	"Nobody asked for the types of this copy yet, so what they are is not known."

	| copy tree |
	copy := YDocument fromUpdate: document asUpdate.
	tree := self pane: #inspectionTypes: of: copy.
	self assert: (tree roots collect: [ :each | each name ] as: Set) equals: #( 'text' 'map' 'xml' ) asSet.
	tree roots do: [ :each | tree children value: each ]
]

{ #category : 'tests' }
YToolsTest >> testXml [

	self assert: (self pane: #inspectionXml: of: (document getXmlFragment: 'xml')) text equals: '<p></p>'
]
