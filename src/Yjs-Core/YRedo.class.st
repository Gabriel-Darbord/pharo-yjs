"
I bring deleted items back, for a YUndoManager. A deletion cannot be taken back, so I insert copies, as near as I can to where the items were, and note in each item what its copy is.

Reference: `Item.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YRedo',
	#superclass : 'Object',
	#instVars : [
		'manager',
		'transaction',
		'step',
		'itemsToRedo'
	],
	#category : 'Yjs-Core-Undo',
	#package : 'Yjs-Core',
	#tag : 'Undo'
}

{ #category : 'instance creation' }
YRedo class >> in: aTransaction for: aManager step: aStep items: aDictionary [

	^ self new
		  setTransaction: aTransaction
		  manager: aManager
		  step: aStep
		  items: aDictionary
]

{ #category : 'private' }
YRedo >> copy: anItem into: aType left: aLeftItem right: aRightItem [

	| copy client id |
	client := transaction document clientId.
	id := YId client: client clock: (transaction store clockOf: client).
	copy := YItem
		        client: client
		        clock: id clock
		        left: aLeftItem
		        right: aRightItem
		        parent: aType
		        parentSub: anItem parentSub
		        content: anItem content copy.
	anItem redone: id.
	copy keep: true.
	copy integrateIn: transaction from: 0.
	^ copy
]

{ #category : 'private' }
YRedo >> copyOf: anItem in: aHolder [

	| item |
	item := anItem.
	[ item isNil or: [ item parent item == aHolder ] ] whileFalse: [ item := item redone ifNotNil: [ :id | self itemAt: id ] ].
	^ item
]

{ #category : 'private' }
YRedo >> isUndone: anItem [

	^ anItem redone isNotNil or: [ (step insertions includesStruct: anItem) or: [ manager hasStepDeleting: anItem id ] ]
]

{ #category : 'private' }
YRedo >> itemAt: anId [

	^ transaction store structStartingAt: anId in: transaction
]

{ #category : 'private' }
YRedo >> lastOwnItemFrom: anItem [
	"Go over the later values of the same key that this undo removes, or another one did. Answer the last item, or nil when somebody else put a value there."

	| left |
	left := anItem.
	[ left right isNotNil and: [ self isUndone: left right ] ] whileTrue: [
			left := left right.
			[ left redone isNil ] whileFalse: [ left := self itemAt: left redone ] ].
	^ left right
		  ifNil: [ left ]
		  ifNotNil: [ nil ]
]

{ #category : 'private' }
YRedo >> neighbourOf: anItem in: aHolder going: aDirection [
	"Answer the nearest item, from anItem on, that is in the type of aHolder itself or by a copy."

	| item |
	item := anItem.
	[ item isNil ] whileFalse: [
			(self copyOf: item in: aHolder) ifNotNil: [ :copy | ^ copy ].
			item := aDirection = #left
				        ifTrue: [ item left ]
				        ifFalse: [ item right ] ].
	^ nil
]

{ #category : 'redoing' }
YRedo >> redo: anItem [
	"Insert a copy of anItem. Answer it, or nil when it has no place any more, or when somebody else changed the same key since."

	| holder parent |
	anItem redone ifNotNil: [ :id | ^ self itemAt: id ].
	holder := anItem parent item.
	(holder isNotNil and: [ holder isDeleted ]) ifTrue: [
			holder := self redoneHolder: holder.
			holder ifNil: [ ^ nil ] ].
	parent := holder ifNil: [ anItem parent ] ifNotNil: [ holder content type ].
	^ anItem parentSub
		  ifNil: [
				  self
					  copy: anItem
					  into: parent
					  left: (self neighbourOf: anItem left in: holder going: #left)
					  right: (self neighbourOf: anItem in: holder going: #right) ]
		  ifNotNil: [ self redoKeyOf: anItem in: parent ]
]

{ #category : 'private' }
YRedo >> redoKeyOf: anItem in: aType [

	| left |
	left := (anItem right isNil or: [ manager ignoresRemoteKeyChanges ])
		        ifTrue: [ aType itemAt: anItem parentSub ]
		        ifFalse: [ (self lastOwnItemFrom: anItem) ifNil: [ ^ nil ] ].
	(left isNotNil and: [ left parent item ~~ aType item ]) ifTrue: [ left := aType itemAt: anItem parentSub ].
	^ self
		  copy: anItem
		  into: aType
		  left: left
		  right: nil
]

{ #category : 'private' }
YRedo >> redoneHolder: anItem [
	"The type that an item belongs to is deleted. Answer the item that holds its copy, after making one if that was going to happen anyway."

	| holder |
	(anItem redone isNil and: [ (itemsToRedo includesKey: anItem) not or: [ (self redo: anItem) isNil ] ]) ifTrue: [ ^ nil ].
	holder := anItem.
	[ holder redone isNil ] whileFalse: [ holder := self itemAt: holder redone ].
	^ holder
]

{ #category : 'initialization' }
YRedo >> setTransaction: aTransaction manager: aManager step: aStep items: aDictionary [

	transaction := aTransaction.
	manager := aManager.
	step := aStep.
	itemsToRedo := aDictionary
]
