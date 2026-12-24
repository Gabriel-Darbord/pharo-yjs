"
I am a dictionary that several programs change at the same time. The keys are strings.

```smalltalk
| document settings |
document := YDocument new.
settings := document getMap: 'settings'.
settings at: 'theme' put: 'dark'.
settings at: 'size' put: 12.
settings removeKey: 'size'.
settings asDictionary. ""an OrderedDictionary('theme'->'dark')""
```

The values are of the kinds that YArray tells. When two programs store something at the same key, one of the two wins, the same one in every copy.

`pending` holds my values as long as I am in no document.

Reference: `YMap.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YMap',
	#superclass : 'YType',
	#instVars : [
		'pending'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'adding' }
YMap >> add: anAssociation [

	self at: anAssociation key put: anAssociation value.
	^ anAssociation
]

{ #category : 'adding' }
YMap >> addAll: aDictionary [
	"Store all the values. Others see them at once."

	| store |
	YContent checkPlacesOf: aDictionary values.
	store := [ aDictionary keysAndValuesDo: [ :key :value | self at: key put: value ] ].
	pending ifNil: [ self transact: store ] ifNotNil: [ store value ].
	^ aDictionary
]

{ #category : 'converting' }
YMap >> asDictionary [
	"Answer a dictionary with my values that does not change with me."

	| dictionary |
	dictionary := OrderedDictionary new.
	self keysAndValuesDo: [ :key :value | dictionary at: key put: value ].
	^ dictionary
]

{ #category : 'history' }
YMap >> asDictionaryIn: aSnapshot [
	"Answer the values that I had at the moment of aSnapshot."

	^ self valuesIn: aSnapshot
]

{ #category : 'converting' }
YMap >> asPlainValue [

	^ self asDictionary collect: [ :each | self plain: each ]
]

{ #category : 'accessing' }
YMap >> associations [

	^ Array streamContents: [ :stream | self associationsDo: [ :each | stream nextPut: each ] ]
]

{ #category : 'enumerating' }
YMap >> associationsDo: aBlock [

	self keysAndValuesDo: [ :key :value | aBlock value: key -> value ]
]

{ #category : 'accessing' }
YMap >> at: aString [

	^ self at: aString ifAbsent: [ KeyNotFound signalFor: aString in: self ]
]

{ #category : 'accessing' }
YMap >> at: aString ifAbsent: aBlock [

	^ pending ifNil: [ self valueAt: aString ifAbsent: aBlock ] ifNotNil: [ pending at: aString ifAbsent: aBlock ]
]

{ #category : 'accessing' }
YMap >> at: aString ifAbsentPut: aBlock [

	^ self at: aString ifAbsent: [ self at: aString put: aBlock value ]
]

{ #category : 'accessing' }
YMap >> at: aString ifPresent: aBlock [

	^ self at: aString ifPresent: aBlock ifAbsent: [ nil ]
]

{ #category : 'accessing' }
YMap >> at: aString ifPresent: aBlock ifAbsent: absentBlock [

	^ aBlock cull: (self at: aString ifAbsent: [ ^ absentBlock value ])
]

{ #category : 'accessing' }
YMap >> at: aString put: anObject [

	| key content |
	key := YValue keyFrom: aString.
	content := YContent for: anObject.
	pending ifNotNil: [ ^ pending at: key put: anObject ].
	self transact: [ :transaction | self putContent: content at: key in: transaction ].
	^ anObject
]

{ #category : 'accessing' }
YMap >> at: aString update: aBlock [
	"Store what aBlock answers for the present value. Two programs that count at the same key do not add up: one of the two values wins."

	^ self at: aString put: (aBlock value: (self at: aString))
]

{ #category : 'accessing' }
YMap >> at: aString update: updateBlock initial: initialBlock [

	^ self at: aString put: (self at: aString ifPresent: updateBlock ifAbsent: initialBlock)
]

{ #category : 'integration' }
YMap >> claimPlacesOfElementsIn: aSet [

	pending valuesDo: [ :each | each claimYjsPlaceIn: aSet ]
]

{ #category : 'enumerating' }
YMap >> collect: aBlock [
	"Answer a dictionary."

	^ self asDictionary collect: aBlock
]

{ #category : 'copying' }
YMap >> copy [
	"Answer a map with my values that is in no document. The shared types in me are copied too."

	^ self copyEmptyType
		  addAll: (self asDictionary collect: [ :each | each asYjsCopy ]);
		  yourself
]

{ #category : 'enumerating' }
YMap >> do: aBlock [

	self keysAndValuesDo: [ :key :value | aBlock value: value ]
]

{ #category : 'testing' }
YMap >> includesKey: aString [

	self at: aString ifAbsent: [ ^ false ].
	^ true
]

{ #category : 'initialization' }
YMap >> initialize [

	super initialize.
	pending := OrderedDictionary new
]

{ #category : 'integration' }
YMap >> integrateInto: aDocument item: anItem [

	| values |
	super integrateInto: aDocument item: anItem.
	values := pending.
	pending := nil.
	values keysAndValuesDo: [ :key :value | self at: key put: value ]
]

{ #category : 'testing' }
YMap >> isDictionary [

	^ true
]

{ #category : 'accessing' }
YMap >> keyAtValue: anObject [

	^ self keyAtValue: anObject ifAbsent: [ nil ]
]

{ #category : 'accessing' }
YMap >> keyAtValue: anObject ifAbsent: aBlock [

	self keysAndValuesDo: [ :key :value | value = anObject ifTrue: [ ^ key ] ].
	^ aBlock value
]

{ #category : 'accessing' }
YMap >> keys [

	^ Array streamContents: [ :stream | self keysDo: [ :each | stream nextPut: each ] ]
]

{ #category : 'enumerating' }
YMap >> keysAndValuesDo: aBlock [

	pending ifNil: [ self keysAndLastValuesDo: aBlock ] ifNotNil: [ pending keysAndValuesDo: aBlock ]
]

{ #category : 'removing' }
YMap >> keysAndValuesRemove: aBlock [
	"Remove what aBlock answers true for, as one change."

	| keys remove |
	keys := OrderedCollection new.
	self keysAndValuesDo: [ :key :value | (aBlock value: key value: value) ifTrue: [ keys add: key ] ].
	remove := [ keys do: [ :key | self removeKey: key ] ].
	pending ifNil: [ self transact: remove ] ifNotNil: [ remove value ]
]

{ #category : 'enumerating' }
YMap >> keysDo: aBlock [

	self keysAndValuesDo: [ :key :value | aBlock value: key ]
]

{ #category : 'observing' }
YMap >> noteChange: aChange in: aTransaction [

	self tellEvent: (YMapEvent target: self change: aChange transaction: aTransaction) in: aTransaction
]

{ #category : 'printing' }
YMap >> printElementsOn: aStream [

	aStream nextPut: $(.
	self associations do: [ :each | aStream print: each ] separatedBy: [ aStream space ].
	aStream nextPut: $)
]

{ #category : 'enumerating' }
YMap >> reject: aBlock [
	"Answer a dictionary."

	^ self asDictionary reject: aBlock
]

{ #category : 'removing' }
YMap >> remove: anObject ifAbsent: aBlock [

	self shouldNotImplement
]

{ #category : 'removing' }
YMap >> removeAll [

	pending ifNotNil: [ ^ pending removeAll ].
	self transact: [ :transaction | self keysDo: [ :each | self deleteAt: each in: transaction ] ]
]

{ #category : 'removing' }
YMap >> removeKey: aString [

	^ self removeKey: aString ifAbsent: [ KeyNotFound signalFor: aString in: self ]
]

{ #category : 'removing' }
YMap >> removeKey: aString ifAbsent: aBlock [
	"Remove the value at a key, and answer it."

	| value |
	value := self at: aString ifAbsent: [ ^ aBlock value ].
	pending ifNotNil: [ ^ pending removeKey: aString ].
	self transact: [ :transaction | self deleteAt: aString in: transaction ].
	^ value
]

{ #category : 'enumerating' }
YMap >> select: aBlock [
	"Answer a dictionary."

	^ self asDictionary select: aBlock
]

{ #category : 'accessing' }
YMap >> size [

	| size |
	size := 0.
	self keysAndValuesDo: [ :key :value | size := size + 1 ].
	^ size
]

{ #category : 'accessing' }
YMap >> values [

	^ Array streamContents: [ :stream | self do: [ :each | stream nextPut: each ] ]
]

{ #category : 'enumerating' }
YMap >> valuesDo: aBlock [

	self do: aBlock
]
