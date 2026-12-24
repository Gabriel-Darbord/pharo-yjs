"
I am an element of an XML document, with a name, attributes and children.

```smalltalk
| element |
element := YXmlElement named: 'a'.
element attributeAt: 'href' put: 'https://pharo.org'.
element add: (YXmlText with: 'Pharo').
element string. ""'<a href=""""https://pharo.org"""">Pharo</a>'""
```

Attributes are strings in XML, but editors store other values too, as in a YMap.

Reference: `YXmlElement.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YXmlElement',
	#superclass : 'YXmlFragment',
	#traits : 'TYXmlNode + TYAttributed',
	#classTraits : 'TYXmlNode classTrait + TYAttributed classTrait',
	#instVars : [
		'nodeName',
		'pendingAttributes'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'instance creation' }
YXmlElement class >> named: aString [

	^ self new setNodeName: (YValue keyFrom: aString)
]

{ #category : 'reading' }
YXmlElement class >> readNewFrom: aDecoder [

	^ self new setNodeName: aDecoder readKey
]

{ #category : 'attributes' }
YXmlElement >> attributeAt: aString put: aValue [

	| key content |
	key := YValue keyFrom: aString.
	content := YContent for: aValue.
	pendingAttributes ifNotNil: [ ^ pendingAttributes at: key put: content lastValue ].
	self transact: [ :transaction | self putContent: content at: key in: transaction ].
	^ aValue
]

{ #category : 'attributes' }
YXmlElement >> attributesDo: aBlock [

	pendingAttributes ifNil: [ self keysAndLastValuesDo: aBlock ] ifNotNil: [ pendingAttributes keysAndValuesDo: aBlock ]
]

{ #category : 'history' }
YXmlElement >> attributesIn: aSnapshot [
	"Answer the attributes that I had at the moment of aSnapshot."

	^ self valuesIn: aSnapshot
]

{ #category : 'integration' }
YXmlElement >> claimPlacesOfElementsIn: aSet [

	super claimPlacesOfElementsIn: aSet.
	pendingAttributes valuesDo: [ :each | each claimYjsPlaceIn: aSet ]
]

{ #category : 'copying' }
YXmlElement >> copy [
	"Answer an element with the same attributes and children that is in no document."

	| copy |
	copy := super copy.
	self attributesDo: [ :key :value | copy attributeAt: key put: value asYjsCopy ].
	^ copy
]

{ #category : 'copying' }
YXmlElement >> copyEmptyType [

	^ self class named: nodeName
]

{ #category : 'initialization' }
YXmlElement >> initialize [

	super initialize.
	nodeName := 'UNDEFINED'.
	pendingAttributes := OrderedDictionary new
]

{ #category : 'integration' }
YXmlElement >> integrateInto: aDocument item: anItem [

	| attributes |
	super integrateInto: aDocument item: anItem.
	attributes := pendingAttributes.
	pendingAttributes := nil.
	attributes keysAndValuesDo: [ :key :value | self attributeAt: key put: value ]
]

{ #category : 'testing' }
YXmlElement >> isXmlElement [

	^ true
]

{ #category : 'accessing' }
YXmlElement >> nodeName [
	"Answer my name. It cannot change: make another element with the same content."

	^ nodeName
]

{ #category : 'obfuscating' }
YXmlElement >> obfuscateWith: anObfuscator [

	nodeName := anObfuscator nodeNameFor: nodeName kind: 'node'
]

{ #category : 'printing' }
YXmlElement >> printXmlOn: aStream [

	| tag |
	tag := nodeName asLowercase.
	aStream
		nextPut: $<;
		nextPutAll: tag.
	(self attributes associations sort: [ :a :b | YUtf16 is: a key before: b key ]) do: [ :each |
			aStream
				space;
				nextPutAll: each key;
				nextPutAll: '="';
				nextPutAll: (YValue textOf: each value);
				nextPut: $" ].
	aStream nextPut: $>.
	super printXmlOn: aStream.
	aStream
		nextPutAll: '</';
		nextPutAll: tag;
		nextPut: $>
]

{ #category : 'attributes' }
YXmlElement >> removeAttribute: aString [

	pendingAttributes ifNotNil: [ ^ pendingAttributes removeKey: aString ifAbsent: [ ] ].
	self transact: [ :transaction | self deleteAt: aString in: transaction ]
]

{ #category : 'initialization' }
YXmlElement >> setNodeName: aString [

	nodeName := aString
]

{ #category : 'writing' }
YXmlElement >> writeOn: anEncoder [

	super writeOn: anEncoder.
	anEncoder writeKey: nodeName
]
