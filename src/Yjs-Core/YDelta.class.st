"
I am a change of a text or a list, or the content of one, told as a row of operations: keep some elements, insert some, delete some. The format is that of the editor Quill, and most web editors read it.

```smalltalk
YDelta new
	retain: 6;
	insert: 'big ' attributes: { 'bold' -> true } asDictionary;
	delete: 3;
	yourself
```

I do not say what I count. Pharo counts the characters of a text, and JavaScript its UTF-16 units, in which an emoji takes two. So a YText has two messages: applyDelta: counts characters and applyUnitDelta: counts units, and a YTextEvent answers a `delta` and a `unitDelta`. Take the units when you talk to a web editor, with asJsonValue and fromJsonValue:.
"
Class {
	#name : 'YDelta',
	#superclass : 'Object',
	#instVars : [
		'operations'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'instance creation' }
YDelta class >> fromJsonValue: aCollection [
	"Answer a delta from the dictionaries that a web editor sends, read from JSON."

	| delta |
	delta := self new.
	aCollection do: [ :each | delta readOperation: each ].
	^ delta
]

{ #category : 'comparing' }
YDelta >> = anObject [

	^ self class = anObject class and: [ operations = anObject operations asOrderedCollection ]
]

{ #category : 'private' }
YDelta >> add: anOperation [

	^ operations add: anOperation
]

{ #category : 'converting' }
YDelta >> asJsonValue [
	"Answer an Array of dictionaries, for JSON."

	^ operations collect: [ :each | each asJsonValue ] as: Array
]

{ #category : 'building' }
YDelta >> delete: anInteger [
	"Delete the next elements."

	self add: (YDeltaDelete length: anInteger)
]

{ #category : 'enumerating' }
YDelta >> do: aBlock [

	operations do: aBlock
]

{ #category : 'comparing' }
YDelta >> hash [

	^ operations size hash
]

{ #category : 'initialization' }
YDelta >> initialize [

	super initialize.
	operations := OrderedCollection new
]

{ #category : 'building' }
YDelta >> insert: anObject [
	"Insert a string, a shared type or another object that a text can hold."

	self insert: anObject attributes: nil
]

{ #category : 'building' }
YDelta >> insert: anObject attributes: aDictionary [

	| content |
	content := anObject asYjsTextContent.
	self
		insertElement: (content isText
				 ifTrue: [ content string ]
				 ifFalse: [ content lastValue ])
		attributes: (YValue attributesFrom: aDictionary)
]

{ #category : 'private' }
YDelta >> insertElement: anObject attributes: aDictionary [

	self add: (YDeltaInsert content: anObject attributes: aDictionary)
]

{ #category : 'testing' }
YDelta >> isEmpty [

	^ operations isEmpty
]

{ #category : 'private' }
YDelta >> noteDeletion: anInteger [

	(operations isNotEmpty and: [ operations last isDelete ])
		ifTrue: [ operations last addLength: anInteger ]
		ifFalse: [ self add: (YDeltaDelete length: anInteger) ]
]

{ #category : 'private' }
YDelta >> noteElements: aCollection [

	(operations isNotEmpty and: [ operations last isInsert ])
		ifTrue: [ operations last addElements: aCollection ]
		ifFalse: [ self insertElement: aCollection asArray attributes: nil ]
]

{ #category : 'private' }
YDelta >> noteRetention: anInteger [

	(operations isNotEmpty and: [ operations last isRetain ])
		ifTrue: [ operations last addLength: anInteger ]
		ifFalse: [ self add: (YDeltaRetain length: anInteger attributes: nil) ]
]

{ #category : 'accessing' }
YDelta >> operations [

	^ operations asArray
]

{ #category : 'printing' }
YDelta >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	operations do: [ :each | aStream print: each ] separatedBy: [ aStream space ].
	aStream nextPut: $)
]

{ #category : 'private' }
YDelta >> readOperation: aDictionary [

	| attributes |
	attributes := aDictionary at: 'attributes' ifAbsent: [ nil ].
	aDictionary at: 'insert' ifPresent: [ :content | ^ self insert: content attributes: attributes ].
	aDictionary at: 'retain' ifPresent: [ :length | ^ self retain: length attributes: attributes ].
	aDictionary at: 'delete' ifPresent: [ :length | ^ self delete: length ].
	YValueError signal: 'This is no operation of a delta'
]

{ #category : 'building' }
YDelta >> retain: anInteger [
	"Keep the next elements as they are."

	self retain: anInteger attributes: nil
]

{ #category : 'building' }
YDelta >> retain: anInteger attributes: aDictionary [
	"Keep the next elements, and change their formatting. An attribute whose value is nil goes away."

	self retainElements: anInteger attributes: (YValue attributesFrom: aDictionary)
]

{ #category : 'private' }
YDelta >> retainElements: anInteger attributes: aDictionary [

	self add: (YDeltaRetain length: anInteger attributes: aDictionary)
]

{ #category : 'private' }
YDelta >> withoutLastRetention [
	"What is kept at the end needs no word."

	[ operations isNotEmpty and: [ operations last isRetain and: [ operations last hasAttributes not ] ] ] whileTrue: [
		operations removeLast ]
]
