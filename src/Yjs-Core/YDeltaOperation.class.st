"
I am one step of a YDelta. `attributes` is a dictionary, or nil when the step says nothing about the formatting.
"
Class {
	#name : 'YDeltaOperation',
	#superclass : 'Object',
	#instVars : [
		'attributes'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'comparing' }
YDeltaOperation >> = anObject [

	^ self class = anObject class and: [ self amount = anObject amount and: [ attributes = anObject attributes ] ]
]

{ #category : 'converting' }
YDeltaOperation >> amount [
	"Answer what I insert, or how many elements I keep or delete."

	self subclassResponsibility
]

{ #category : 'applying' }
YDeltaOperation >> applyAt: aPosition inUnits: aBoolean [
	"Do what I say at a YTextPosition, and leave it behind what I did. aBoolean tells whether I count UTF-16 units or characters."

	self subclassResponsibility
]

{ #category : 'converting' }
YDeltaOperation >> asJsonValue [

	| result |
	result := OrderedDictionary new.
	result at: self name put: self amount asYjsPlainValue.
	attributes ifNotNil: [ result at: 'attributes' put: attributes ].
	^ result
]

{ #category : 'accessing' }
YDeltaOperation >> attributes [

	^ attributes
]

{ #category : 'private' }
YDeltaOperation >> attributes: aDictionaryOrNil [
	"A strange program can write an attribute whose name JavaScript loses. A delta of Yjs does not have it."

	| kept |
	aDictionaryOrNil ifNil: [ ^ attributes := nil ].
	kept := YValue withoutLostKey: aDictionaryOrNil.
	attributes := kept isEmpty ifFalse: [ kept ]
]

{ #category : 'private' }
YDeltaOperation >> givenAttributes [

	^ attributes ifNil: [ OrderedDictionary new ]
]

{ #category : 'testing' }
YDeltaOperation >> hasAttributes [

	^ attributes isNotNil
]

{ #category : 'comparing' }
YDeltaOperation >> hash [

	^ self amount hash
]

{ #category : 'testing' }
YDeltaOperation >> isDelete [

	^ false
]

{ #category : 'testing' }
YDeltaOperation >> isInsert [

	^ false
]

{ #category : 'testing' }
YDeltaOperation >> isRetain [

	^ false
]

{ #category : 'converting' }
YDeltaOperation >> name [
	"Answer the name that I have in the format."

	self subclassResponsibility
]

{ #category : 'printing' }
YDeltaOperation >> printOn: aStream [

	aStream
		nextPutAll: self name;
		nextPut: $(;
		print: self amount.
	attributes ifNotNil: [
			aStream space.
			attributes associations do: [ :each | aStream print: each ] separatedBy: [ aStream space ] ].
	aStream nextPut: $)
]
