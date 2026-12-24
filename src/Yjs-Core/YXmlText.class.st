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
YXmlText >> elementsOf: aValue [

	aValue isString ifTrue: [ ^ (YUtf16 unitsFrom: aValue) asArray collect: [ :each | YUtf16 unitsFrom: each asString ] ].
	^ (aValue isCollection and: [ aValue isSequenceable ])
		  ifTrue: [ aValue asArray ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'private' }
YXmlText >> openTag: aString attributes: aValue on: aStream [

	aStream
		nextPut: $<;
		nextPutAll: aString.
	(self tagAttributesOf: aValue) do: [ :each |
			aStream
				space;
				nextPutAll: each key;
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
					  tags := given associations sort: [ :a :b | YUtf16 is: a key before: b key ].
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
	"JavaScript goes through a string and an array as through an object whose keys are the positions from 0. It sorts all keys as texts, so 10 comes before 2. The elements of a string are its units, and half of a pair is written as U+FFFD."

	| attributes |
	attributes := aValue isDictionary
		              ifTrue: [ aValue associations ]
		              ifFalse: [ (self elementsOf: aValue) collectWithIndex: [ :each :index | (index - 1) printString -> each ] ].
	^ attributes sort: [ :a :b | YUtf16 is: a key before: b key ]
]
