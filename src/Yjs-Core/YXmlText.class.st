"
I am a text in an XML document. My formatting becomes elements when I am printed.

Reference: `YXmlText.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YXmlText',
	#superclass : 'YText',
	#traits : 'TYXmlNode',
	#classTraits : 'TYXmlNode classTrait',
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'private' }
YXmlText >> openTag: aString attributes: aValue on: aStream [

	aStream
		nextPut: $<;
		nextPutAll: aString.
	(self tagAttributesOf: aValue) do: [ :each |
			aStream
				space;
				nextPutAll: each key asString;
				nextPutAll: '="';
				nextPutAll: (YValue textOf: each value);
				nextPut: $" ].
	aStream nextPut: $>
]

{ #category : 'accessing' }
YXmlText >> string [
	"Answer my text, with an element around each piece for each of its attributes."

	^ String streamContents: [ :stream |
			  self readable visiblePartsDo: [ :element :given |
					  | tags |
					  tags := given associations sort: [ :a :b | a key < b key ].
					  tags do: [ :each | self openTag: each key attributes: each value on: stream ].
					  stream nextPutAll: (YValue textOf: element).
					  tags reverseDo: [ :each |
							  stream
								  nextPutAll: '</';
								  nextPutAll: each key;
								  nextPut: $> ] ] ]
]

{ #category : 'private' }
YXmlText >> tagAttributesOf: aValue [
	"JavaScript goes through a string and an array as through an object whose keys are the positions from 0."

	aValue isDictionary ifTrue: [ ^ aValue associations sort: [ :a :b | a key < b key ] ].
	aValue isArray ifTrue: [ ^ aValue collectWithIndex: [ :each :index | index - 1 -> each ] ].
	aValue isString ifFalse: [ ^ #(  ) ].
	^ aValue asArray collectWithIndex: [ :each :index | index - 1 -> each asString ]
]
