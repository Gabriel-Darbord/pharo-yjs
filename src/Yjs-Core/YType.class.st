"
I am the superclass of the shared types: collections that several programs change at the same time, each its own copy, and that become the same when the changes have gone round.

I have two parts, and a subclass uses one or both. `start` is the first YItem of a list, and `entries` maps a key to the last YItem that was stored there.

A type is either a root of a document, known by its `name`, or an element of another type, whose YItem is `item`. A type that was created with `new` belongs to no document yet: put it in another type, and it stays there.

Changes of mine are told to whoever asks with whenChangedDo:, and changes in me or in a type inside of me with whenChangedInsideDo:.

I am equal only to myself, as two types with the same content still are two places in the document.

Reference: `AbstractType.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YType',
	#superclass : 'Collection',
	#instVars : [
		'document',
		'item',
		'name',
		'entries',
		'start',
		'length',
		'markers',
		'announcer',
		'hasFormatting',
		'hasPairs'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'reading' }
YType class >> classes [
	"Answer the kinds of types in the order of their numbers in the format."

	^ {
		  YArray.
		  YMap.
		  YText.
		  YXmlElement.
		  YXmlFragment.
		  YXmlHook.
		  YXmlText }
]

{ #category : 'instance creation' }
YType class >> new: anInteger [
	"I grow as needed."

	^ self new
]

{ #category : 'instance creation' }
YType class >> readFrom: aDecoder [
	"Answer a new type of the kind that the bytes name."

	| number |
	number := aDecoder readTypeRef.
	^ (self classes at: number + 1 ifAbsent: [ YDecodeError signal: 'Unknown kind of type: ' , number printString ]) readNewFrom:
		  aDecoder
]

{ #category : 'reading' }
YType class >> readNewFrom: aDecoder [
	"Answer a new instance of me. aDecoder holds more only for some kinds."

	^ self new
]

{ #category : 'instance creation' }
YType class >> withAll: aCollection [

	^ self new
		  addAll: aCollection;
		  yourself
]

{ #category : 'comparing' }
YType >> = anObject [

	^ self == anObject
]

{ #category : 'private - changing' }
YType >> addItemWith: aContent left: aLeftItem right: aRightItem key: aString in: aTransaction [
	"Answer a new item between two others."

	| client new |
	client := aTransaction document clientId.
	new := YItem
		       client: client
		       clock: (aTransaction store clockOf: client)
		       left: aLeftItem
		       right: aRightItem
		       parent: self
		       parentSub: aString
		       content: aContent.
	new integrateIn: aTransaction from: 0.
	^ new
]

{ #category : 'private - items' }
YType >> addLength: anInteger [

	length := length + anInteger
]

{ #category : 'observing' }
YType >> announcer [

	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'private - changing' }
YType >> appendContents: aCollection in: aTransaction [
	"Insert behind everything, also behind what is deleted at the end."

	| last |
	last := (markers ifNotNil: [ markers last ]) ifNil: [ start ] ifNotNil: [ :marker | marker item ].
	last ifNotNil: [ [ last right isNil ] whileFalse: [ last := last right ] ].
	self insertContents: aCollection after: last in: aTransaction
]

{ #category : 'converting' }
YType >> asPlainValue [
	"Answer what I hold as strings, Arrays, dictionaries and other objects that belong to no document. A root whose kind nobody told is nil."

	^ nil
]

{ #category : 'integration' }
YType >> asYjsContent [

	self checkHasNoPlace.
	^ YContentType type: self
]

{ #category : 'copying' }
YType >> asYjsCopy [

	^ self copy
]

{ #category : 'converting' }
YType >> asYjsPlainValue [

	^ self asPlainValue
]

{ #category : 'converting' }
YType >> asYjsTextContent [

	^ self asYjsContent
]

{ #category : 'private - items' }
YType >> beFormatted [
	"A formatting mark came into my list. A search that begins somewhere in the middle would miss it, so there are no markers any more."

	hasFormatting := true.
	markers := nil
]

{ #category : 'integration' }
YType >> beRootOf: aDocument named: aString [

	name := aString.
	self integrateInto: aDocument item: nil
]

{ #category : 'private - items' }
YType >> beWithPairs [
	"A character that takes two UTF-16 units came into my list."

	hasPairs := true
]

{ #category : 'integration' }
YType >> checkHasNoPlace [

	document ifNotNil: [ YError signal: 'This type is in a document already. Put a copy of it there.' ]
]

{ #category : 'integration' }
YType >> claimPlacesOfElementsIn: aSet [
	"Do what claimYjsPlaceIn: says for what I hold while I am in no document."

	
]

{ #category : 'integration' }
YType >> claimYjsPlaceIn: aSet [

	self checkHasNoPlace.
	(aSet includes: self) ifTrue: [ YError signal: 'A shared type can stand in one place only' ].
	aSet add: self.
	self claimPlacesOfElementsIn: aSet
]

{ #category : 'private - items' }
YType >> clearMarkers [

	markers ifNotNil: [ markers clear ]
]

{ #category : 'private - items' }
YType >> collectItemsIn: aStore [
	"Nobody needs what is in me any more."

	self itemsDo: [ :each | each replaceByGarbageIn: aStore ].
	entries ifNotNil: [
			entries valuesDo: [ :last |
					| each |
					each := last.
					[ each isNil ] whileFalse: [
							each replaceByGarbageIn: aStore.
							each := each left ] ] ].
	start := entries := nil
]

{ #category : 'copying' }
YType >> copy [

	self subclassResponsibility
]

{ #category : 'copying' }
YType >> copyEmptyType [
	"Answer a new type of my kind for an undo, which brings my elements back one by one."

	^ self class new
]

{ #category : 'private - changing' }
YType >> deleteAt: aString in: aTransaction [

	(self itemAt: aString) ifNotNil: [ :last | last deleteIn: aTransaction ]
]

{ #category : 'private - changing' }
YType >> deleteFrom: index length: count in: aTransaction [
	"Delete count elements behind the first index ones."

	| rest left place marker |
	count = 0 ifTrue: [ ^ self ].
	rest := index.
	place := start.
	marker := markers ifNotNil: [ markers find: index ].
	marker ifNotNil: [
			place := marker item.
			rest := index - marker index ].
	[ place isNotNil and: [ rest > 0 ] ] whileTrue: [
			place isVisible ifTrue: [
					rest < place length ifTrue: [ aTransaction store structStartingAt: (place id plus: rest) in: aTransaction ].
					rest := rest - place length ].
			place := place right ].
	left := count.
	[ left > 0 and: [ place isNotNil ] ] whileTrue: [
			place isDeleted ifFalse: [
					left < place length ifTrue: [ aTransaction store structStartingAt: (place id plus: left) in: aTransaction ].
					place deleteIn: aTransaction.
					left := left - place length ].
			place := place right ].
	markers ifNotNil: [ markers shiftFrom: index by: left - count ]
]

{ #category : 'enumerating' }
YType >> do: aBlock [

	self elementsDo: aBlock
]

{ #category : 'accessing' }
YType >> document [
	"Answer the YDocument that I am in, or nil."

	^ document
]

{ #category : 'private - reading' }
YType >> elementAt: index [
	"Answer the element behind the first index ones."

	| rest place marker |
	rest := index.
	place := start.
	marker := markers ifNotNil: [ markers find: index ].
	marker ifNotNil: [
			place := marker item.
			rest := index - marker index ].
	[ place isNil ] whileFalse: [
			place isVisible ifTrue: [
					rest < place length ifTrue: [ ^ place content values at: rest + 1 ].
					rest := rest - place length ].
			place := place right ].
	^ self errorSubscriptBounds: index + 1
]

{ #category : 'private - reading' }
YType >> elementsDo: aBlock [

	self visibleItemsDo: [ :each | each content values do: aBlock ]
]

{ #category : 'private - items' }
YType >> entries [
	"Answer a dictionary from each key to the last item that was stored there, deleted or not."

	^ entries ifNil: [ entries := OrderedDictionary new ]
]

{ #category : 'private - items' }
YType >> firstItemAt: aString [
	"Answer the first item that was stored at a key, or nil."

	| first |
	first := self itemAt: aString.
	first ifNil: [ ^ nil ].
	[ first left isNil ] whileFalse: [ first := first left ].
	^ first
]

{ #category : 'integration' }
YType >> giveRootTo: aType [

	self itemsDo: [ :each | each parent: aType ].
	self entries valuesDo: [ :last |
			| each |
			each := last.
			[ each isNil ] whileFalse: [
					each parent: aType.
					each := each left ] ].
	aType
		setStart: start
		entries: entries
		length: length
		announcer: announcer;
		beRootOf: document named: name.
	hasFormatting ifTrue: [ aType beFormatted ].
	hasPairs ifTrue: [ aType beWithPairs ]
]

{ #category : 'testing' }
YType >> hasFormatting [

	^ hasFormatting
]

{ #category : 'testing' }
YType >> hasPairs [
	"Answer whether a character that takes two UTF-16 units ever came into my list. Without one, characters and units count the same."

	^ hasPairs
]

{ #category : 'comparing' }
YType >> hash [

	^ self identityHash
]

{ #category : 'private - items' }
YType >> indexOfItem: anItem [
	"Answer the position, as Pharo counts, of the first element of anItem."

	| index each |
	index := 1.
	each := start.
	[ each isNil or: [ each == anItem ] ] whileFalse: [
			each isVisible ifTrue: [ index := index + each characterLength ].
			each := each right ].
	^ index
]

{ #category : 'initialization' }
YType >> initialize [

	super initialize.
	length := 0.
	hasFormatting := false.
	hasPairs := false
]

{ #category : 'private - changing' }
YType >> insertContents: aCollection after: anItem in: aTransaction [
	"Insert behind anItem, or at the beginning when it is nil."

	| left right |
	left := anItem.
	right := anItem ifNil: [ start ] ifNotNil: [ anItem right ].
	aCollection do: [ :each |
			left := self
				        addItemWith: each
				        left: left
				        right: right
				        key: nil
				        in: aTransaction ]
]

{ #category : 'private - changing' }
YType >> insertContents: aCollection at: index in: aTransaction [
	"Insert behind the first index elements."

	| rest marker place count |
	index = 0 ifFalse: [
			rest := index.
			place := start.
			marker := markers ifNotNil: [ markers find: index ].
			marker ifNotNil: [
					place := marker item.
					rest := index - marker index.
					rest = 0 ifTrue: [
							place := place previousVisible.
							(place isNotNil and: [ place isVisible ]) ifTrue: [ rest := place length ] ] ].
			[ place isNil or: [ place isVisible and: [ rest <= place length ] ] ] whileFalse: [
					place isVisible ifTrue: [ rest := rest - place length ].
					place := place right ].
			(place isNotNil and: [ rest < place length ]) ifTrue: [
				aTransaction store structStartingAt: (place id plus: rest) in: aTransaction ] ].
	markers ifNotNil: [
			count := aCollection inject: 0 into: [ :sum :each | sum + each length ].
			markers shiftFrom: index by: count ].
	self insertContents: aCollection after: place in: aTransaction
]

{ #category : 'integration' }
YType >> integrateInto: aDocument item: anItem [
	"I became an element of a type of aDocument. My subclasses then add what I held before."

	document := aDocument.
	item := anItem
]

{ #category : 'testing' }
YType >> isDeleted [
	"Answer whether somebody took me out of the document."

	^ item isNotNil and: [ item isDeleted ]
]

{ #category : 'testing' }
YType >> isInDocument [

	^ document isNotNil
]

{ #category : 'testing' }
YType >> isInside: aType [
	"Answer whether I am aType, or an element of it at any depth."

	| type |
	type := self.
	[ type isNotNil ] whileTrue: [
			type == aType ifTrue: [ ^ true ].
			type := type parent ].
	^ false
]

{ #category : 'testing' }
YType >> isXmlElement [

	^ false
]

{ #category : 'testing' }
YType >> isXmlFragment [

	^ false
]

{ #category : 'private - items' }
YType >> item [
	"Answer the item that holds me, or nil for a root."

	^ item
]

{ #category : 'private - items' }
YType >> item: anItem takesOver: another [
	"anItem and another, which is behind it, become one item."

	markers ifNotNil: [ markers item: anItem takesOver: another ]
]

{ #category : 'private - items' }
YType >> itemAt: aString [

	^ entries ifNotNil: [ entries at: aString ifAbsent: [ nil ] ]
]

{ #category : 'private - items' }
YType >> itemAt: aString put: anItem [

	self entries at: aString put: anItem
]

{ #category : 'private - items' }
YType >> itemsDo: aBlock [
	"Evaluate aBlock with every item of my list, deleted or not. It may change the list behind the item."

	| each |
	each := start.
	[ each isNil ] whileFalse: [
			aBlock value: each.
			each := each right ]
]

{ #category : 'private - reading' }
YType >> keysAndLastValuesDo: aBlock [

	entries ifNotNil: [
		entries keysAndValuesDo: [ :key :last | last isDeleted ifFalse: [ aBlock value: key value: last content lastValue ] ] ]
]

{ #category : 'private - items' }
YType >> length [
	"Answer the number of elements in my list, where a text counts in UTF-16 units."

	^ length
]

{ #category : 'private - items' }
YType >> markers [

	^ markers
]

{ #category : 'integration' }
YType >> missingClientFor: anItem in: aStore [

	^ nil
]

{ #category : 'accessing' }
YType >> name [
	"Answer my name when I am a root of a document, or nil."

	^ name
]

{ #category : 'observing' }
YType >> noteChange: aChange in: aTransaction [
	"I was changed. Places that I remember may be wrong when others did it."

	aTransaction isLocal ifFalse: [ self clearMarkers ]
]

{ #category : 'obfuscating' }
YType >> obfuscateWith: anObfuscator [
	"Only the nodes of XML have a name that tells something."

	
]

{ #category : 'accessing' }
YType >> parent [
	"Answer the type that I am an element of, or nil."

	^ item ifNotNil: [ item parent ]
]

{ #category : 'converting' }
YType >> plain: anObject [
	"Answer an element without shared types."

	^ anObject asYjsPlainValue
]

{ #category : 'printing' }
YType >> printPlainOn: aStream [
	"Write what JavaScript writes for me in a string. Texts and XML types have their own."

	aStream nextPutAll: '[object Object]'
]

{ #category : 'private - changing' }
YType >> putContent: aContent at: aString in: aTransaction [

	self
		addItemWith: aContent
		left: (self itemAt: aString)
		right: nil
		key: aString
		in: aTransaction
]

{ #category : 'integration' }
YType >> rootIn: aDocument [

	^ self
]

{ #category : 'integration' }
YType >> setStart: anItem entries: aDictionary length: anInteger announcer: anAnnouncer [

	start := anItem.
	entries := aDictionary.
	length := anInteger.
	announcer := anAnnouncer
]

{ #category : 'private - items' }
YType >> start [

	^ start
]

{ #category : 'private - items' }
YType >> start: anItem [

	start := anItem
]

{ #category : 'observing' }
YType >> stopTelling: anObject [
	"End the subscriptions of anObject."

	announcer ifNotNil: [ announcer unsubscribe: anObject ]
]

{ #category : 'integration' }
YType >> takeOver: aType [
	"Become what aType is, a root whose kind nobody had told yet."

	aType giveRootTo: self
]

{ #category : 'observing' }
YType >> tellEvent: anEvent in: aTransaction [

	| type |
	type := self.
	[ type isNil ] whileFalse: [
			aTransaction noteEvent: anEvent in: type.
			type := type parent ].
	announcer ifNotNil: [ announcer announce: anEvent ]
]

{ #category : 'observing' }
YType >> tellInside: aCollection in: aTransaction [

	| events |
	(announcer isNil or: [ self isDeleted ]) ifTrue: [ ^ self ].
	events := aCollection reject: [ :each | each target isDeleted ].
	events do: [ :each | each currentTarget: self ].
	announcer announce:
		(YInsideEvent target: self events: (events sorted: [ :a :b | a path size <= b path size ]) transaction: aTransaction)
]

{ #category : 'private - changing' }
YType >> transact: aBlock [

	^ document transact: aBlock
]

{ #category : 'integration' }
YType >> typeIn: aStore [

	^ self
]

{ #category : 'private' }
YType >> unitsBefore: anInteger [
	"Answer how many elements stand before the one at anInteger, as JavaScript counts them."

	^ anInteger - 1
]

{ #category : 'private - reading' }
YType >> valueAt: aString ifAbsent: aBlock [

	| last |
	last := self itemAt: aString.
	^ (last isNil or: [ last isDeleted ])
		  ifTrue: [ aBlock value ]
		  ifFalse: [ last content lastValue ]
]

{ #category : 'history' }
YType >> valuesIn: aSnapshot [
	"Answer the values at my keys that I had at the moment of aSnapshot."

	| result |
	result := OrderedDictionary new.
	document transact: [ :transaction |
			aSnapshot cutItemsIn: transaction.
			self entries keysAndValuesDo: [ :key :last |
					| item |
					item := last.
					[ item isNil or: [ aSnapshot knows: item ] ] whileFalse: [ item := item left ].
					(item isNotNil and: [ aSnapshot includes: item ]) ifTrue: [ result at: key put: item content lastValue ] ] ].
	^ result
]

{ #category : 'private - items' }
YType >> visibleItemsDo: aBlock [

	self itemsDo: [ :each | each isVisible ifTrue: [ aBlock value: each ] ]
]

{ #category : 'observing' }
YType >> whenChangedDo: aBlock [
	"Evaluate aBlock with a YEvent after each transaction that changed me. Answer the subscription, which stops with `unregister`."

	^ self whenChangedDo: aBlock for: aBlock receiver
]

{ #category : 'observing' }
YType >> whenChangedDo: aBlock for: anObject [
	"The subscription belongs to anObject, which stops it with stopTelling:."

	^ self announcer when: YEvent do: aBlock for: anObject
]

{ #category : 'observing' }
YType >> whenChangedInsideDo: aBlock [
	"Evaluate aBlock with a YInsideEvent after each transaction that changed me or a type inside of me."

	^ self whenChangedInsideDo: aBlock for: aBlock receiver
]

{ #category : 'observing' }
YType >> whenChangedInsideDo: aBlock for: anObject [

	^ self announcer when: YInsideEvent do: aBlock for: anObject
]

{ #category : 'writing' }
YType >> writeOn: anEncoder [

	anEncoder writeTypeRef: (YType classes indexOf: self class) - 1
]

{ #category : 'writing' }
YType >> writeParentOn: anEncoder [
	"Write in an item what it belongs to."

	item ifNotNil: [ ^ item id writeParentOn: anEncoder ].
	anEncoder
		writeParentIsRoot: true;
		writeName: name
]
