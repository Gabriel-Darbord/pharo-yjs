"
I am a run of elements with their place in a shared type.

- `left` and `right` are my neighbours now, in the list of items of my type.
- `origin` and `rightOrigin` are the YIds of the neighbours that I had when I was inserted. They never change, every copy of the document knows them, and they decide my place among items that others inserted at the same spot: see integrateIn:from:.
- `parent` is the type I belong to. Before I am integrated it may be a YId or the name of a root type.
- `parentSub` is the key when I am the value of a key, else nil. The items of one key form a list too, whose last one counts.
- `content` is the YContent that I carry.
- `redone` is the YId of the item that brought me back after an undo.
- `isDeleted` tells that my content does not count any more. I keep my place, because others may refer to me.
- `isKept` protects my content from garbage collection while an undo manager may need it.
- `isMarked` tells that a YSearchMarker points to me.
- `isCountable` tells whether my elements count in the length of the type.

Reference: `Item.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns). The order of concurrent items comes from the YATA algorithm.
"
Class {
	#name : 'YItem',
	#superclass : 'YStruct',
	#instVars : [
		'origin',
		'rightOrigin',
		'left',
		'right',
		'parent',
		'parentSub',
		'content',
		'redone',
		'isDeleted',
		'isKept',
		'isMarked',
		'isCountable'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'instance creation' }
YItem class >> client: aClient clock: aClock left: aLeftItem right: aRightItem parent: aType parentSub: aString content: aContent [
	"Answer an item for a change that is made now."

	^ self new
		  setClient: aClient clock: aClock length: aContent length;
		  setOrigin: (aLeftItem ifNotNil: [ aLeftItem lastId ]) rightOrigin: (aRightItem ifNotNil: [ aRightItem id ]);
		  setLeft: aLeftItem right: aRightItem;
		  setParent: aType parentSub: aString;
		  setContent: aContent
]

{ #category : 'instance creation' }
YItem class >> client: aClient clock: aClock origin: aLeftId rightOrigin: aRightId parent: aParent parentSub: aString content: aContent [
	"Answer an item that was read from an update: it knows its neighbours by name only."

	^ self new
		  setClient: aClient clock: aClock length: aContent length;
		  setOrigin: aLeftId rightOrigin: aRightId;
		  setParent: aParent parentSub: aString;
		  setContent: aContent
]

{ #category : 'garbage' }
YItem >> beKept: aBoolean [

	isKept := aBoolean
]

{ #category : 'joining' }
YItem >> canTakeOver: anItem [
	"Answer whether anItem follows me in every way. What either of us has taken over already makes no difference."

	^ self class == anItem class and: [
			  isDeleted = anItem isDeleted and: [
				  (anItem follows: self) and: [ redone isNil and: [ anItem redone isNil and: [ content canMergeWith: anItem content ] ] ] ] ]
]

{ #category : 'accessing' }
YItem >> characterLength [
	"Answer my length as Pharo counts it."

	^ content characterLength
]

{ #category : 'garbage' }
YItem >> collectIn: aStore [
	"Forget my content, but keep my place."

	content collectIn: aStore.
	content := YContentDeleted length: length
]

{ #category : 'accessing' }
YItem >> content [

	^ content
]

{ #category : 'integration' }
YItem >> deleteIn: aTransaction [

	isDeleted ifTrue: [ ^ self ].
	(isCountable and: [ parentSub isNil ]) ifTrue: [ parent addLength: length negated ].
	isDeleted := true.
	aTransaction deleteSet addClient: client clock: clock length: length.
	aTransaction noteChange: parentSub of: parent.
	content deleteIn: aTransaction
]

{ #category : 'integration' }
YItem >> firstOfList [
	"Answer the first item of the list that I belong to: the list of my key, or the one of the type."

	^ parentSub ifNil: [ parent start ] ifNotNil: [ parent firstItemAt: parentSub ]
]

{ #category : 'joining' }
YItem >> follows: anItem [
	"Answer whether I was inserted right behind the last element of anItem, and am still there."

	^ anItem right == self and: [
			  origin isNotNil and: [
					  origin clock = (anItem endClock - 1) and: [
						  origin client = client and: [
							  client = anItem client and: [ clock = anItem endClock and: [ rightOrigin = anItem rightOrigin ] ] ] ] ] ]
]

{ #category : 'integration' }
YItem >> forgetPlace [

	left := right := parent := nil
]

{ #category : 'integration' }
YItem >> hasConflict [
	"Answer whether there are items between the neighbours that I was inserted between."

	^ left ifNil: [ right isNil or: [ right left isNotNil ] ] ifNotNil: [ left right ~~ right ]
]

{ #category : 'initialization' }
YItem >> initialize [

	super initialize.
	isDeleted := false.
	isKept := false.
	isMarked := false
]

{ #category : 'integration' }
YItem >> integrateIn: aTransaction from: offset [
	"Take my place in the type I belong to."

	offset > 0 ifTrue: [ self skip: offset in: aTransaction ].
	parent ifNil: [ ^ (YGarbage client: client clock: clock length: length) integrateIn: aTransaction from: 0 ].
	self hasConflict ifTrue: [ left := self leftAmongConflictsIn: aTransaction store ].
	self linkIn: aTransaction.
	(parentSub isNil and: [ self isVisible ]) ifTrue: [ parent addLength: length ].
	aTransaction store add: self.
	content integrateItem: self in: aTransaction.
	aTransaction noteChange: parentSub of: parent.
	(parent isDeleted or: [ parentSub isNotNil and: [ right isNotNil ] ]) ifTrue: [ self deleteIn: aTransaction ]
]

{ #category : 'testing' }
YItem >> isCountable [

	^ isCountable
]

{ #category : 'testing' }
YItem >> isDeleted [

	^ isDeleted
]

{ #category : 'testing' }
YItem >> isItem [

	^ true
]

{ #category : 'testing' }
YItem >> isKept [

	^ isKept
]

{ #category : 'testing' }
YItem >> isMarked [

	^ isMarked
]

{ #category : 'accessing' }
YItem >> isMarked: aBoolean [

	isMarked := aBoolean
]

{ #category : 'testing' }
YItem >> isVisible [
	"Answer whether my elements count in the length of the type."

	^ isCountable and: [ isDeleted not ]
]

{ #category : 'garbage' }
YItem >> keep: aBoolean [
	"Protect me and all that I am in from garbage collection, or stop it."

	| item |
	item := self.
	[ item isNotNil and: [ item isKept ~= aBoolean ] ] whileTrue: [
			item beKept: aBoolean.
			item := item parent item ]
]

{ #category : 'accessing' }
YItem >> left [

	^ left
]

{ #category : 'accessing' }
YItem >> left: anItem [

	left := anItem
]

{ #category : 'integration' }
YItem >> leftAmongConflictsIn: aStore [
	"Others inserted items at my spot. Answer the one that I come after, by the rule that everybody follows:
	- Items with the same origin are in the order of their clients.
	- An item stays together with the ones that were inserted after it.
	- The lines between an item and its origin do not cross."

	| result item beforeOrigin conflicting |
	result := left.
	item := left ifNil: [ self firstOfList ] ifNotNil: [ left right ].
	beforeOrigin := IdentitySet new.
	conflicting := IdentitySet new.
	[ item isNotNil and: [ item ~~ right ] ] whileTrue: [
			beforeOrigin add: item.
			conflicting add: item.
			origin = item origin
				ifTrue: [
						item client < client
							ifTrue: [
									result := item.
									conflicting := IdentitySet new ]
							ifFalse: [ rightOrigin = item rightOrigin ifTrue: [ ^ result ] ] ]
				ifFalse: [
						| other |
						item origin ifNil: [ ^ result ].
						other := aStore structAt: item origin.
						(beforeOrigin includes: other) ifFalse: [ ^ result ].
						(conflicting includes: other) ifFalse: [
								result := item.
								conflicting := IdentitySet new ] ].
			item := item right ].
	^ result
]

{ #category : 'integration' }
YItem >> linkIn: aTransaction [
	"Go into the list behind `left`. The last item of a key is its value, and the one before it is deleted."

	left
		ifNil: [
				right := self firstOfList.
				parentSub ifNil: [ parent start: self ] ]
		ifNotNil: [
				right := left right.
				left right: self ].
	right ifNotNil: [ ^ right left: self ].
	parentSub ifNil: [ ^ self ].
	parent itemAt: parentSub put: self.
	left ifNotNil: [ left deleteIn: aTransaction ]
]

{ #category : 'garbage' }
YItem >> markDeleted [

	isDeleted := true
]

{ #category : 'integration' }
YItem >> missingClientIn: aStore [

	{
		origin.
		rightOrigin.
		parent } do: [ :each | each ifNotNil: [ (each missingClientFor: self in: aStore) ifNotNil: [ :missing | ^ missing ] ] ].
	^ nil
]

{ #category : 'accessing' }
YItem >> nextVisible [
	"Answer the next item that is not deleted, or nil."

	| item |
	item := right.
	[ item isNotNil and: [ item isDeleted ] ] whileTrue: [ item := item right ].
	^ item
]

{ #category : 'obfuscating' }
YItem >> obfuscateWith: anObfuscator [

	content obfuscateWith: anObfuscator.
	(parentSub isNil or: [ parentSub isEmpty ]) ifFalse: [ parentSub := anObfuscator keyFor: parentSub ].
	anObfuscator countItem
]

{ #category : 'accessing' }
YItem >> origin [

	^ origin
]

{ #category : 'accessing' }
YItem >> parent [

	^ parent
]

{ #category : 'accessing' }
YItem >> parent: aType [

	parent := aType
]

{ #category : 'accessing' }
YItem >> parentSub [

	^ parentSub
]

{ #category : 'accessing' }
YItem >> previousVisible [
	"Answer the item before me that is not deleted, or nil."

	| item |
	item := left.
	[ item isNotNil and: [ item isDeleted ] ] whileTrue: [ item := item left ].
	^ item
]

{ #category : 'printing' }
YItem >> printOn: aStream [

	super printOn: aStream.
	isDeleted ifTrue: [ aStream nextPutAll: ' deleted' ].
	aStream
		space;
		print: content
]

{ #category : 'accessing' }
YItem >> redone [

	^ redone
]

{ #category : 'accessing' }
YItem >> redone: anId [

	redone := anId
]

{ #category : 'garbage' }
YItem >> replaceByGarbageIn: aStore [
	"The type that I belong to is collected, so nobody needs my place either."

	content collectIn: aStore.
	aStore replace: self by: (YGarbage client: client clock: clock length: length)
]

{ #category : 'integration' }
YItem >> resolveIn: aTransaction [
	"All that I need is there: replace the names by the objects. A neighbour that was cut or joined since has another name now. I have no parent when it is garbage already."

	| store neighbour |
	store := aTransaction store.
	origin ifNotNil: [ left := store structEndingAt: origin in: aTransaction ].
	rightOrigin ifNotNil: [ right := store structStartingAt: rightOrigin in: aTransaction ].
	((left isNotNil and: [ left isItem not ]) or: [ right isNotNil and: [ right isItem not ] ]) ifTrue: [ ^ self forgetPlace ].
	parent ifNotNil: [ ^ parent := parent typeIn: store ].
	neighbour := left ifNil: [ right ].
	neighbour ifNotNil: [
			parent := neighbour parent.
			parentSub := neighbour parentSub ]
]

{ #category : 'integration' }
YItem >> resolveRootIn: aDocument [

	parent ifNotNil: [ parent := parent rootIn: aDocument ]
]

{ #category : 'accessing' }
YItem >> right [

	^ right
]

{ #category : 'accessing' }
YItem >> right: anItem [

	right := anItem
]

{ #category : 'accessing' }
YItem >> rightOrigin [

	^ rightOrigin
]

{ #category : 'initialization' }
YItem >> setContent: aContent [

	content := aContent.
	isCountable := aContent isCountable
]

{ #category : 'initialization' }
YItem >> setLeft: aLeftItem right: aRightItem [

	left := aLeftItem.
	right := aRightItem
]

{ #category : 'initialization' }
YItem >> setOrigin: aLeftId rightOrigin: aRightId [

	origin := aLeftId.
	rightOrigin := aRightId
]

{ #category : 'initialization' }
YItem >> setParent: aParent parentSub: aString [

	parent := aParent.
	parentSub := aString
]

{ #category : 'integration' }
YItem >> skip: offset in: aTransaction [
	"My first offset elements are in the document already."

	clock := clock + offset.
	length := length - offset.
	content := content splitAt: offset.
	left := aTransaction store structEndingAt: (YId client: client clock: clock - 1) in: aTransaction.
	origin := left lastId.
	left isItem ifFalse: [ self forgetPlace ]
]

{ #category : 'splitting' }
YItem >> splitAt: anInteger in: aTransaction [
	"Keep my first anInteger elements, and answer an item with the others."

	| rest |
	(content cutsPairAt: anInteger) ifTrue: [ aTransaction noteCutPairAt: (YId client: client clock: clock + anInteger) ].
	rest := self class
		        client: client
		        clock: clock + anInteger
		        left: self
		        right: right
		        parent: parent
		        parentSub: parentSub
		        content: (content splitAt: anInteger).
	rest
		setOrigin: (YId client: client clock: clock + anInteger - 1) rightOrigin: rightOrigin;
		beKept: isKept.
	isDeleted ifTrue: [ rest markDeleted ].
	redone ifNotNil: [ rest redone: (redone plus: anInteger) ].
	right ifNotNil: [ right left: rest ].
	(right isNil and: [ parentSub isNotNil ]) ifTrue: [ parent itemAt: parentSub put: rest ].
	right := rest.
	length := anInteger.
	aTransaction mergeLater: rest.
	^ rest
]

{ #category : 'garbage' }
YItem >> takeMarksOf: aStruct [
	"aStruct is the same in the document that I am copied from. What it says decides whether I can be joined with others and thrown away."

	aStruct isItem ifFalse: [ ^ self ].
	redone := aStruct redone.
	isKept := aStruct isKept
]

{ #category : 'joining' }
YItem >> takeOver: anItem [

	content mergeWith: anItem content.
	parent item: self takesOver: anItem.
	anItem isKept ifTrue: [ isKept := true ].
	right := anItem right.
	right ifNotNil: [ right left: self ].
	length := length + anItem length.
	(parentSub isNotNil and: [ right isNil ]) ifTrue: [ parent itemAt: parentSub put: self ]
]

{ #category : 'accessing' }
YItem >> type [

	^ content type
]

{ #category : 'splitting' }
YItem >> withoutFirst: anInteger [
	"Answer an item for my elements but the first anInteger ones, when I belong to an update and not to a document."

	^ self class
		  client: client
		  clock: clock + anInteger
		  origin: (YId client: client clock: clock + anInteger - 1)
		  rightOrigin: rightOrigin
		  parent: parent
		  parentSub: parentSub
		  content: (content splitAt: anInteger)
]

{ #category : 'writing' }
YItem >> writeOn: anEncoder from: offset [
	"The parent can be left out when a neighbour tells it."

	| leftId |
	leftId := offset > 0
		          ifTrue: [ YId client: client clock: clock + offset - 1 ]
		          ifFalse: [ origin ].
	anEncoder writeInfo: content ref + (leftId ifNil: [ 0 ] ifNotNil: [ 128 ]) + (rightOrigin ifNil: [ 0 ] ifNotNil: [ 64 ])
		+ (parentSub ifNil: [ 0 ] ifNotNil: [ 32 ]).
	leftId ifNotNil: [ anEncoder writeLeftId: leftId ].
	rightOrigin ifNotNil: [ anEncoder writeRightId: rightOrigin ].
	(leftId isNil and: [ rightOrigin isNil ]) ifTrue: [
			parent writeParentOn: anEncoder.
			parentSub ifNotNil: [ anEncoder writeName: parentSub ] ].
	content writeOn: anEncoder from: offset
]
