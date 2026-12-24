"
I put the findings of a YTextChangeReader into a YDelta. What follows each other and is of the same kind becomes one operation.

`action` is the kind of the operation that is not written yet: #retain, #delete, #insert or nil. It takes its attributes when it is finished, so the reader finishes it before it changes `currentAttributes` or `changedAttributes`, which belong to the reader.
"
Class {
	#name : 'YDeltaBuilder',
	#superclass : 'Object',
	#instVars : [
		'delta',
		'action',
		'count',
		'content',
		'currentAttributes',
		'changedAttributes'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'instance creation' }
YDeltaBuilder class >> current: aDictionary changed: anotherDictionary [

	^ self new setCurrent: aDictionary changed: anotherDictionary
]

{ #category : 'private' }
YDeltaBuilder >> addInsertion: anObject [

	| attributes |
	attributes := currentAttributes reject: [ :each | each isNil ].
	delta insertElement: anObject attributes: (attributes isNotEmpty ifTrue: [ attributes ])
]

{ #category : 'private' }
YDeltaBuilder >> begin: aSymbol [

	action == aSymbol ifTrue: [ ^ self ].
	self finish.
	action := aSymbol
]

{ #category : 'building' }
YDeltaBuilder >> delete: anInteger [

	anInteger = 0 ifTrue: [ ^ self ].
	self begin: #delete.
	count := count + anInteger
]

{ #category : 'accessing' }
YDeltaBuilder >> delta [
	"Answer the delta. Nothing can be added any more."

	self finish.
	delta withoutLastRetention.
	^ delta
]

{ #category : 'finishing' }
YDeltaBuilder >> finish [

	action == #insert ifTrue: [ self addInsertion: content contents ].
	action == #delete ifTrue: [ delta delete: count ].
	action == #retain ifTrue: [
		delta retainElements: count attributes: (changedAttributes isNotEmpty ifTrue: [ changedAttributes copy ]) ].
	action := nil.
	count := 0
]

{ #category : 'finishing' }
YDeltaBuilder >> finishInsertion [
	"The attributes of the text that comes next are other ones."

	action == #insert ifTrue: [ self finish ]
]

{ #category : 'finishing' }
YDeltaBuilder >> finishRetention [
	"What is kept from here on changes in another way."

	action == #retain ifTrue: [ self finish ]
]

{ #category : 'initialization' }
YDeltaBuilder >> initialize [

	super initialize.
	delta := YDelta new.
	count := 0
]

{ #category : 'building' }
YDeltaBuilder >> insertElement: anObject [
	"Something that is no text has an operation of its own."

	self
		finish;
		addInsertion: anObject
]

{ #category : 'building' }
YDeltaBuilder >> insertText: aString [

	action == #insert ifFalse: [
			self begin: #insert.
			content := WriteStream on: String new ].
	content nextPutAll: aString
]

{ #category : 'building' }
YDeltaBuilder >> retain: anInteger [

	anInteger = 0 ifTrue: [ ^ self ].
	self begin: #retain.
	count := count + anInteger
]

{ #category : 'initialization' }
YDeltaBuilder >> setCurrent: aDictionary changed: anotherDictionary [

	currentAttributes := aDictionary.
	changedAttributes := anotherDictionary
]
