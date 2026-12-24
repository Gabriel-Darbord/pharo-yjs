"
I am a list of the nodes of an XML document that several programs edit: YXmlElements and YXmlTexts. The editors ProseMirror and Tiptap keep their document in one.

```smalltalk
| document fragment paragraph |
document := YDocument new.
fragment := document getXmlFragment: 'prosemirror'.
paragraph := YXmlElement named: 'paragraph'.
paragraph add: (YXmlText with: 'Hello').
fragment add: paragraph.
fragment string. ""'<paragraph>Hello</paragraph>'""
```

Reference: `YXmlFragment.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YXmlFragment',
	#superclass : 'YArray',
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'changing' }
YXmlFragment >> add: aNode after: anotherNode [
	"Insert aNode right behind anotherNode, or at the beginning when that is nil."

	self insertAll: { aNode } after: anotherNode.
	^ aNode
]

{ #category : 'private' }
YXmlFragment >> appendAll: aCollection [
	"Unlike an array, Yjs puts new nodes before the deleted ones at the end."

	self insertAll: aCollection at: self size + 1
]

{ #category : 'converting' }
YXmlFragment >> asPlainValue [

	^ self string
]

{ #category : 'enumerating' }
YXmlFragment >> elementsNamed: aString [
	"Answer all elements inside of me with this name, whatever the case of its letters."

	^ Array streamContents: [ :stream | self elementsNamed: aString do: [ :each | stream nextPut: each ] ]
]

{ #category : 'enumerating' }
YXmlFragment >> elementsNamed: aString do: aBlock [

	self nodesDo: [ :each | (each isXmlElement and: [ each nodeName sameAs: aString ]) ifTrue: [ aBlock value: each ] ]
]

{ #category : 'private' }
YXmlFragment >> eventClass [

	^ YXmlEvent
]

{ #category : 'accessing' }
YXmlFragment >> firstChild [
	"Answer my first node, or nil."

	^ self at: 1 ifAbsent: [ nil ]
]

{ #category : 'enumerating' }
YXmlFragment >> firstElementNamed: aString [

	self elementsNamed: aString do: [ :each | ^ each ].
	^ nil
]

{ #category : 'initialization' }
YXmlFragment >> initialize [

	super initialize.
	markers := nil
]

{ #category : 'changing' }
YXmlFragment >> insertAll: aCollection after: aNode [

	| contents |
	contents := YContent allFor: aCollection.
	(aNode isNotNil and: [ (self includes: aNode) not ]) ifTrue: [ NotFound signalFor: aNode ].
	pending ifNotNil: [ ^ self insertAll: aCollection at: (self indexOf: aNode) + 1 ].
	self transact: [ :transaction | self insertContents: contents after: (aNode ifNotNil: [ aNode item ]) in: transaction ]
]

{ #category : 'testing' }
YXmlFragment >> isXmlElement [

	^ false
]

{ #category : 'testing' }
YXmlFragment >> isXmlFragment [

	^ true
]

{ #category : 'enumerating' }
YXmlFragment >> nodesDo: aBlock [
	"Evaluate aBlock with every node inside of me, each before its children."

	self do: [ :each |
			aBlock value: each.
			each isXmlFragment ifTrue: [ each nodesDo: aBlock ] ]
]

{ #category : 'printing' }
YXmlFragment >> printOn: aStream [

	super printNameOn: aStream.
	aStream
		nextPut: $(;
		print: self string;
		nextPut: $)
]

{ #category : 'printing' }
YXmlFragment >> printPlainOn: aStream [

	self printXmlOn: aStream
]

{ #category : 'printing' }
YXmlFragment >> printXmlOn: aStream [

	self do: [ :each | aStream nextPutAll: (YValue textOf: each) ]
]

{ #category : 'accessing' }
YXmlFragment >> string [
	"Answer me as the text of an XML document. Yjs does not escape characters such as < in it, and neither do I."

	^ String streamContents: [ :stream | self printXmlOn: stream ]
]
