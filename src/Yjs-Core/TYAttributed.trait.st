"
I give a shared type named attributes beside its list: `attributeAt:put:` and so on. The values are the same as in a YMap.

My users say how the attributes are read and changed: `attributeAt:put:`, `attributesDo:` and `removeAttribute:`.
"
Trait {
	#name : 'TYAttributed',
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'attributes' }
TYAttributed >> attributeAt: aString [

	^ self attributeAt: aString ifAbsent: [ KeyNotFound signalFor: aString in: self ]
]

{ #category : 'attributes' }
TYAttributed >> attributeAt: aString ifAbsent: aBlock [

	self attributesDo: [ :key :value | key = aString ifTrue: [ ^ value ] ].
	^ aBlock value
]

{ #category : 'attributes' }
TYAttributed >> attributeAt: aString put: aValue [

	self explicitRequirement
]

{ #category : 'attributes' }
TYAttributed >> attributes [
	"Answer a dictionary with my attributes that does not change with me."

	| attributes |
	attributes := OrderedDictionary new.
	self attributesDo: [ :key :value | attributes at: key put: value ].
	^ attributes
]

{ #category : 'attributes' }
TYAttributed >> attributesDo: aBlock [
	"Evaluate aBlock with the name and the value of each attribute."

	self explicitRequirement
]

{ #category : 'attributes' }
TYAttributed >> hasAttribute: aString [

	self attributeAt: aString ifAbsent: [ ^ false ].
	^ true
]

{ #category : 'attributes' }
TYAttributed >> removeAttribute: aString [
	"Remove an attribute if I have it."

	self explicitRequirement
]
