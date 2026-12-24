"
I keep the next `length` elements. With attributes, they get that formatting, and an attribute that is nil goes away.
"
Class {
	#name : 'YDeltaRetain',
	#superclass : 'YDeltaOperation',
	#instVars : [
		'length'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'instance creation' }
YDeltaRetain class >> length: anInteger attributes: aDictionary [

	^ self new
		  setLength: anInteger;
		  attributes: aDictionary;
		  yourself
]

{ #category : 'private' }
YDeltaRetain >> addLength: anInteger [

	length := length + anInteger
]

{ #category : 'converting' }
YDeltaRetain >> amount [

	^ length
]

{ #category : 'applying' }
YDeltaRetain >> applyAt: aPosition inUnits: aBoolean [

	aPosition
		format: (aBoolean
				 ifTrue: [ length ]
				 ifFalse: [ aPosition unitsForNext: length ])
		attributes: self givenAttributes
]

{ #category : 'testing' }
YDeltaRetain >> isRetain [

	^ true
]

{ #category : 'accessing' }
YDeltaRetain >> length [

	^ length
]

{ #category : 'converting' }
YDeltaRetain >> name [

	^ 'retain'
]

{ #category : 'initialization' }
YDeltaRetain >> setLength: anInteger [

	(anInteger isInteger and: [ anInteger >= 0 ]) ifFalse: [ YValueError signal: 'A length must be a whole number from 0 on' ].
	length := anInteger
]
