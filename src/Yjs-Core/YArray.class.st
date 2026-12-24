"
I am a list that several programs change at the same time. I answer to the messages of a sequence, with the first element at 1.

```smalltalk
| document list |
document := YDocument new.
list := document getArray: 'list'.
list addAll: #( 1 2 3 ).
list add: 0 beforeIndex: 1.
list removeAt: 4.
list asArray. ""#(0 1 2)""
```

An element is a string, a number, a boolean, nil, a ByteArray, an Array or a dictionary of these, a shared type that is in no document yet, or a YDocument. An Array or a dictionary is copied, and does not change any more. Use a YArray or a YMap for one that people edit together.

When two programs insert at the same place, both insertions stay, one after the other. When one deletes what another one deletes too, it is deleted once. There is no way to move an element: remove it and add it again, and know that two programs that do this at once leave it there twice.

`pending` holds my elements as long as I am in no document.

Reference: `YArray.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YArray',
	#superclass : 'YType',
	#instVars : [
		'pending'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'copying' }
YArray >> , aCollection [
	"Answer an Array."

	^ self asArray , aCollection
]

{ #category : 'adding' }
YArray >> add: anObject [
	"Add anObject at the end."

	self appendAll: { anObject }.
	^ anObject
]

{ #category : 'adding' }
YArray >> add: anObject afterIndex: anInteger [

	^ self add: anObject beforeIndex: anInteger + 1
]

{ #category : 'adding' }
YArray >> add: anObject beforeIndex: anInteger [

	self insertAll: { anObject } at: anInteger.
	^ anObject
]

{ #category : 'adding' }
YArray >> addAll: aCollection [
	"Add the elements at the end. Others see them all at once."

	self appendAll: aCollection.
	^ aCollection
]

{ #category : 'adding' }
YArray >> addAllFirst: aCollection [

	self insertAll: aCollection at: 1.
	^ aCollection
]

{ #category : 'adding' }
YArray >> addFirst: anObject [

	^ self add: anObject beforeIndex: 1
]

{ #category : 'adding' }
YArray >> addLast: anObject [

	^ self add: anObject
]

{ #category : 'accessing' }
YArray >> allButFirst [

	^ self allButFirst: 1
]

{ #category : 'accessing' }
YArray >> allButFirst: anInteger [
	"Answer an Array."

	^ self asArray allButFirst: anInteger
]

{ #category : 'accessing' }
YArray >> allButLast [

	^ self allButLast: 1
]

{ #category : 'accessing' }
YArray >> allButLast: anInteger [
	"Answer an Array."

	^ self asArray allButLast: anInteger
]

{ #category : 'private' }
YArray >> appendAll: aCollection [

	| contents |
	contents := YContent allFor: aCollection.
	pending ifNotNil: [ ^ pending addAllLast: aCollection ].
	contents isEmpty ifFalse: [ self transact: [ :transaction | self appendContents: contents in: transaction ] ]
]

{ #category : 'history' }
YArray >> asArrayIn: aSnapshot [
	"Answer the elements that I had at the moment of aSnapshot."

	^ Array streamContents: [ :stream |
			  document transact: [ :transaction |
					  aSnapshot cutItemsIn: transaction.
					  self itemsDo: [ :each |
						  (each isCountable and: [ aSnapshot includes: each ]) ifTrue: [ stream nextPutAll: each content values ] ] ] ]
]

{ #category : 'converting' }
YArray >> asPlainValue [

	^ self asArray collect: [ :each | self plain: each ]
]

{ #category : 'accessing' }
YArray >> at: anInteger [

	^ self at: anInteger ifAbsent: [ self errorSubscriptBounds: anInteger ]
]

{ #category : 'accessing' }
YArray >> at: anInteger ifAbsent: aBlock [

	(anInteger between: 1 and: self size) ifFalse: [ ^ aBlock value ].
	^ pending ifNil: [ self elementAt: anInteger - 1 ] ifNotNil: [ pending at: anInteger ]
]

{ #category : 'accessing' }
YArray >> at: anInteger put: anObject [
	"Delete the element there and insert anObject. Others see both changes at once."

	self checkIndex: anInteger limit: self size.
	self changeWith: { anObject } do: [
			self removeAt: anInteger.
			self insertAll: { anObject } at: anInteger ].
	^ anObject
]

{ #category : 'private' }
YArray >> changeWith: aCollection do: aBlock [
	"Do several changes as one. The new elements are checked first, so that nothing changes when one of them cannot be stored."

	YContent allFor: aCollection.
	pending ifNotNil: [ ^ aBlock value ].
	self transact: aBlock
]

{ #category : 'private' }
YArray >> checkIndex: anInteger limit: limit [

	(anInteger isInteger and: [ anInteger between: 1 and: limit ]) ifFalse: [ self errorSubscriptBounds: anInteger ]
]

{ #category : 'integration' }
YArray >> claimPlacesOfElementsIn: aSet [

	pending do: [ :each | each claimYjsPlaceIn: aSet ]
]

{ #category : 'enumerating' }
YArray >> collectWithIndex: aBlock [
	"Answer an Array."

	^ self asArray collectWithIndex: aBlock
]

{ #category : 'copying' }
YArray >> copy [
	"Answer an array with my elements that is in no document. The shared types in me are copied too."

	^ self copyEmptyType
		  addAll: (self asArray collect: [ :each | each asYjsCopy ]);
		  yourself
]

{ #category : 'copying' }
YArray >> copyFrom: first to: last [
	"Answer an Array."

	^ self asArray copyFrom: first to: last
]

{ #category : 'enumerating' }
YArray >> do: aBlock [

	pending ifNil: [ self elementsDo: aBlock ] ifNotNil: [ pending do: aBlock ]
]

{ #category : 'private' }
YArray >> eventClass [

	^ YArrayEvent
]

{ #category : 'accessing' }
YArray >> first [

	^ self at: 1 ifAbsent: [ self errorEmptyCollection ]
]

{ #category : 'accessing' }
YArray >> first: anInteger [

	^ self copyFrom: 1 to: anInteger
]

{ #category : 'accessing' }
YArray >> indexOf: anObject [
	"Answer the position of the first element that equals anObject, or 0."

	self withIndexDo: [ :each :index | each = anObject ifTrue: [ ^ index ] ].
	^ 0
]

{ #category : 'accessing' }
YArray >> indexOf: anObject ifAbsent: aBlock [

	| index |
	index := self indexOf: anObject.
	^ index = 0
		  ifTrue: [ aBlock value ]
		  ifFalse: [ index ]
]

{ #category : 'initialization' }
YArray >> initialize [

	super initialize.
	pending := OrderedCollection new.
	markers := YSearchMarkers on: self
]

{ #category : 'adding' }
YArray >> insertAll: aCollection at: anInteger [
	"Insert the elements so that the first of them is at anInteger. To insert at the end, anInteger is my size plus one."

	| contents |
	self checkIndex: anInteger limit: self size + 1.
	contents := YContent allFor: aCollection.
	pending ifNotNil: [ ^ pending := (pending first: anInteger - 1) , aCollection , (pending allButFirst: anInteger - 1) ].
	contents isEmpty ifFalse: [ self transact: [ :transaction | self insertContents: contents at: anInteger - 1 in: transaction ] ]
]

{ #category : 'integration' }
YArray >> integrateInto: aDocument item: anItem [

	| elements |
	super integrateInto: aDocument item: anItem.
	elements := pending.
	pending := nil.
	elements ifNotEmpty: [ self insertAll: elements at: 1 ]
]

{ #category : 'testing' }
YArray >> isSequenceable [

	^ true
]

{ #category : 'converting' }
YArray >> joinUsing: separator [

	^ self asArray joinUsing: separator
]

{ #category : 'accessing' }
YArray >> keys [
	"Answer the positions of my elements."

	^ 1 to: self size
]

{ #category : 'enumerating' }
YArray >> keysAndValuesDo: aBlock [

	self withIndexDo: [ :each :index | aBlock value: index value: each ]
]

{ #category : 'accessing' }
YArray >> last [

	^ self at: self size ifAbsent: [ self errorEmptyCollection ]
]

{ #category : 'accessing' }
YArray >> last: anInteger [

	^ self copyFrom: self size - anInteger + 1 to: self size
]

{ #category : 'observing' }
YArray >> noteChange: aChange in: aTransaction [

	super noteChange: aChange in: aTransaction.
	self tellEvent: (self eventClass target: self change: aChange transaction: aTransaction) in: aTransaction
]

{ #category : 'converting' }
YArray >> readStream [

	^ self asArray readStream
]

{ #category : 'removing' }
YArray >> remove: anObject ifAbsent: aBlock [
	"Remove the first element that equals anObject."

	| index |
	index := self indexOf: anObject.
	^ index = 0
		  ifTrue: [ aBlock value ]
		  ifFalse: [ self removeAt: index ]
]

{ #category : 'removing' }
YArray >> removeAll [

	self removeFrom: 1 to: self size
]

{ #category : 'removing' }
YArray >> removeAt: anInteger [
	"Remove the element there, and answer it."

	| element |
	element := self at: anInteger.
	self removeFrom: anInteger to: anInteger.
	^ element
]

{ #category : 'removing' }
YArray >> removeFirst [

	self isEmpty ifTrue: [ self errorEmptyCollection ].
	^ self removeAt: 1
]

{ #category : 'removing' }
YArray >> removeFirst: anInteger [
	"Remove the first elements, and answer them."

	| removed |
	removed := self first: anInteger.
	self removeFrom: 1 to: anInteger.
	^ removed
]

{ #category : 'removing' }
YArray >> removeFrom: first to: last [

	last < first ifTrue: [ ^ self ].
	self checkIndex: first limit: self size.
	self checkIndex: last limit: self size.
	pending ifNotNil: [ ^ pending removeFrom: first to: last ].
	self transact: [ :transaction | self deleteFrom: first - 1 length: last - first + 1 in: transaction ]
]

{ #category : 'removing' }
YArray >> removeLast [

	self isEmpty ifTrue: [ self errorEmptyCollection ].
	^ self removeAt: self size
]

{ #category : 'removing' }
YArray >> removeLast: anInteger [
	"Remove the last elements, and answer them."

	| removed |
	removed := self last: anInteger.
	self removeFrom: self size - anInteger + 1 to: self size.
	^ removed
]

{ #category : 'enumerating' }
YArray >> reverseDo: aBlock [

	self asArray reverseDo: aBlock
]

{ #category : 'converting' }
YArray >> reversed [

	^ self asArray reversed
]

{ #category : 'accessing' }
YArray >> second [

	^ self at: 2
]

{ #category : 'accessing' }
YArray >> size [

	^ pending ifNil: [ length ] ifNotNil: [ pending size ]
]

{ #category : 'private' }
YArray >> species [

	^ OrderedCollection
]

{ #category : 'accessing' }
YArray >> third [

	^ self at: 3
]

{ #category : 'enumerating' }
YArray >> with: aCollection collect: aBlock [
	"Answer an Array."

	^ self asArray with: aCollection collect: aBlock
]

{ #category : 'enumerating' }
YArray >> with: aCollection do: aBlock [

	self asArray with: aCollection do: aBlock
]

{ #category : 'enumerating' }
YArray >> withIndexDo: aBlock [

	| index |
	index := 0.
	self do: [ :each | aBlock value: each value: (index := index + 1) ]
]
