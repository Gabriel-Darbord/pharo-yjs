"
I am a place in a list or a text that stays right when others change it, such as a cursor. An index moves when somebody types before it. I remember the element beside me instead.

```smalltalk
| document text cursor |
document := YDocument new.
text := document getText: 'text'.
text insert: 'world' at: 1.
cursor := YRelativePosition in: text at: 3.
text insert: 'Hello ' at: 1.
(cursor positionIn: document) index. ""9""
```

`assoc` tells which neighbour I hold on to. From 0 on it is the element behind me, below 0 the one before me: that matters when somebody types exactly where I am.

`item` names that element. Without one I am at the end or the beginning of a type, which `type` or `rootName` names.

asBytes and asJsonValue are what other programs exchange, as Yjs does.

Reference: `RelativePosition.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YRelativePosition',
	#superclass : 'Object',
	#instVars : [
		'item',
		'type',
		'rootName',
		'assoc'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YRelativePosition class >> fromBytes: aByteArray [

	| reader kind position |
	reader := YReader on: aByteArray.
	kind := reader readUint.
	kind > 2 ifTrue: [ YDecodeError signal: 'Unknown kind of relative position: ' , kind printString ].
	position := self
		            item: (kind = 0 ifTrue: [ reader readId ])
		            type: (kind = 2 ifTrue: [ reader readId ])
		            rootName: (kind = 1 ifTrue: [ reader readString ])
		            assoc: (reader atEnd
				             ifTrue: [ 0 ]
				             ifFalse: [ reader readInt ]).
	reader atEnd ifFalse: [ YDecodeError signal: 'There are bytes after the position' ].
	^ position
]

{ #category : 'instance creation' }
YRelativePosition class >> fromJsonValue: aDictionary [

	^ self
		  item: (self idFrom: (aDictionary at: 'item' ifAbsent: [ nil ]))
		  type: (self idFrom: (aDictionary at: 'type' ifAbsent: [ nil ]))
		  rootName: (aDictionary at: 'tname' ifAbsent: [ nil ])
		  assoc: ((aDictionary at: 'assoc' ifAbsent: [ nil ]) ifNil: [ 0 ])
]

{ #category : 'private' }
YRelativePosition class >> idFrom: aDictionary [

	^ aDictionary ifNotNil: [ YId client: (aDictionary at: 'client') clock: (aDictionary at: 'clock') ]
]

{ #category : 'instance creation' }
YRelativePosition class >> in: aType at: anInteger [
	"Answer the place before the element at anInteger. The place behind everything is the size of aType plus one."

	^ self in: aType at: anInteger assoc: 0
]

{ #category : 'instance creation' }
YRelativePosition class >> in: aType at: anInteger assoc: anAssoc [
	"When anAssoc is below 0, hold on to the element before the place."

	(anInteger between: 1 and: aType size + 1) ifFalse: [ aType errorSubscriptBounds: anInteger ].
	^ self in: aType atUnit: (aType unitsBefore: anInteger) assoc: anAssoc
]

{ #category : 'instance creation' }
YRelativePosition class >> in: aType atUnit: index assoc: anAssoc [
	"index counts as JavaScript does, from 0 and in UTF-16 units."

	| rest last |
	aType isInDocument ifFalse: [ YError signal: 'A type that is in no document has no places' ].
	rest := index.
	anAssoc < 0 ifTrue: [
			index = 0 ifTrue: [ ^ self item: nil in: aType assoc: anAssoc ].
			rest := index - 1 ].
	aType itemsDo: [ :each |
			each isVisible ifTrue: [
					each length > rest ifTrue: [ ^ self item: (each id plus: rest) in: aType assoc: anAssoc ].
					rest := rest - each length ].
			last := each ].
	^ self item: ((anAssoc < 0 and: [ last isNotNil ]) ifTrue: [ last lastId ]) in: aType assoc: anAssoc
]

{ #category : 'instance creation' }
YRelativePosition class >> item: anId in: aType assoc: anInteger [

	^ self
		  item: anId
		  type: (aType item ifNotNil: [ :item | item id ])
		  rootName: aType name
		  assoc: anInteger
]

{ #category : 'instance creation' }
YRelativePosition class >> item: anId type: aTypeId rootName: aString assoc: anInteger [

	^ self new
		  setItem: anId
		  type: aTypeId
		  rootName: aString
		  assoc: anInteger
]

{ #category : 'comparing' }
YRelativePosition >> = anObject [

	^ self class = anObject class and: [
		  item = anObject item and: [ type = anObject type and: [ rootName = anObject rootName and: [ assoc = anObject assoc ] ] ] ]
]

{ #category : 'converting' }
YRelativePosition >> asBytes [

	^ YWriter streamContents: [ :writer |
			  item
				  ifNotNil: [
						  writer
							  writeUint: 0;
							  writeId: item ]
				  ifNil: [
						  rootName
							  ifNotNil: [
									  writer
										  writeUint: 1;
										  writeString: rootName ]
							  ifNil: [
									  writer
										  writeUint: 2;
										  writeId: type ] ].
			  writer writeInt: assoc ]
]

{ #category : 'converting' }
YRelativePosition >> asJsonValue [
	"Answer a dictionary with the names that Yjs uses, for JSON."

	| result |
	result := OrderedDictionary new.
	type ifNotNil: [ result at: 'type' put: (self jsonOf: type) ].
	(rootName isNil or: [ rootName isEmpty ]) ifFalse: [ result at: 'tname' put: rootName ].
	item ifNotNil: [ result at: 'item' put: (self jsonOf: item) ].
	result at: 'assoc' put: assoc.
	^ result
]

{ #category : 'accessing' }
YRelativePosition >> assoc [

	^ assoc
]

{ #category : 'comparing' }
YRelativePosition >> hash [

	^ (item hash bitXor: type hash) bitXor: rootName hash
]

{ #category : 'accessing' }
YRelativePosition >> item [
	"Answer the YId of the element that I hold on to, or nil."

	^ item
]

{ #category : 'private' }
YRelativePosition >> jsonOf: anId [

	^ OrderedDictionary new
		  at: 'client' put: anId client;
		  at: 'clock' put: anId clock;
		  yourself
]

{ #category : 'private' }
YRelativePosition >> positionAt: aStruct offset: anInteger [
	"Count what stands before the element."

	| units characters each |
	aStruct isItem ifFalse: [ ^ nil ].
	units := characters := 0.
	aStruct parent isDeleted ifFalse: [
			aStruct isVisible ifTrue: [
					units := anInteger + (assoc < 0
						          ifTrue: [ 1 ]
						          ifFalse: [ 0 ]).
					characters := aStruct content charactersForUnits: units ].
			each := aStruct left.
			[ each isNil ] whileFalse: [
					each isVisible ifTrue: [
							units := units + each length.
							characters := characters + each characterLength ].
					each := each left ] ].
	^ YPosition
		  type: aStruct parent
		  index: characters + 1
		  unitIndex: units
		  assoc: assoc
]

{ #category : 'locating' }
YRelativePosition >> positionIn: aDocument [
	"Answer a YPosition, or nil when aDocument does not have the element yet, or has nothing of it any more."

	^ self positionIn: aDocument followingRedone: true
]

{ #category : 'locating' }
YRelativePosition >> positionIn: aDocument followingRedone: aBoolean [
	"When an element was deleted and an undo brought it back, aBoolean tells whether I go to where it is now."

	| store found |
	store := aDocument store.
	item ifNotNil: [
			(store clockOf: item client) <= item clock ifTrue: [ ^ nil ].
			^ store structAt: item followingRedone: aBoolean do: [ :struct :offset | self positionAt: struct offset: offset ] ].
	found := rootName ifNotNil: [ aDocument rootNamed: rootName ] ifNil: [
			         (store clockOf: type client) <= type clock ifTrue: [ ^ nil ].
			         store structAt: type followingRedone: aBoolean do: [ :struct :offset | struct type ] ].
	found ifNil: [ ^ nil ].
	^ assoc < 0
		  ifTrue: [
				  YPosition
					  type: found
					  index: 1
					  unitIndex: 0
					  assoc: assoc ]
		  ifFalse: [
				  YPosition
					  type: found
					  index: found size + 1
					  unitIndex: found length
					  assoc: assoc ]
]

{ #category : 'printing' }
YRelativePosition >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	item ifNotNil: [ aStream print: item ] ifNil: [ aStream print: (rootName ifNil: [ type ]) ].
	assoc < 0 ifTrue: [ aStream nextPutAll: ' behind' ].
	aStream nextPut: $)
]

{ #category : 'accessing' }
YRelativePosition >> rootName [

	^ rootName
]

{ #category : 'initialization' }
YRelativePosition >> setItem: anId type: aTypeId rootName: aString assoc: anInteger [

	item := anId.
	type := aTypeId.
	rootName := aString.
	assoc := anInteger
]

{ #category : 'accessing' }
YRelativePosition >> type [
	"Answer the YId of the item that holds the type I am in, or nil when it is a root."

	^ type
]
