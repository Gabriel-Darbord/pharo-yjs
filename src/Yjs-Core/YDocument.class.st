"
I am a document that several programs edit at the same time. Each has a copy, changes it without asking anybody, and sends its updates to the others. When all the copies have the same updates they are the same, in whichever order the updates came.

What I hold is in named shared types, the roots. Everybody asks for the same name and the same kind:

```smalltalk
| here there |
here := YDocument new.
there := YDocument new.
here whenUpdatedDo: [ :event | there applyUpdate: event update ].
(here getMap: 'settings') at: 'theme' put: 'dark'.
(there getMap: 'settings') at: 'theme'. ""'dark'""
```

Several changes that belong together go in a transaction. The others get them as one update:

```smalltalk
here transact: [
	(here getArray: 'list') add: 1; add: 2 ]
```

`clientId` tells my changes from those of others. It is a random number, and no two copies that change the document may have the same one.

A transaction and an update keep other processes of the image waiting. Reading does not: see `critical:`.

Reference: `Doc.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YDocument',
	#superclass : 'Object',
	#instVars : [
		'clientId',
		'guid',
		'collectionId',
		'isCollecting',
		'collectFilter',
		'meta',
		'autoLoad',
		'shouldLoad',
		'roots',
		'store',
		'transaction',
		'pendingTransactions',
		'subdocuments',
		'item',
		'isLoaded',
		'isSynced',
		'isDestroyed',
		'announcer',
		'session',
		'mutex'
	],
	#category : 'Yjs-Core-Document',
	#package : 'Yjs-Core',
	#tag : 'Document'
}

{ #category : 'instance creation' }
YDocument class >> fromUpdate: aByteArray [
	"Answer a new document with the content of an update in version 1 of the format."

	^ self new
		  applyUpdate: aByteArray;
		  yourself
]

{ #category : 'instance creation' }
YDocument class >> fromUpdateV2: aByteArray [

	^ self new
		  applyUpdateV2: aByteArray;
		  yourself
]

{ #category : 'instance creation' }
YDocument class >> guid: aString options: aDictionary [
	"Answer a document that stands in another one, which says how it should be handled."

	^ self new setGuid: aString options: aDictionary
]

{ #category : 'accessing' }
YDocument class >> newClientId [
	"Answer a random number of 32 bits. A UUID takes its bits from a source that is new in every start of the image, unlike a random generator that was saved with it."

	^ UUID new asInteger bitAnd: 16rFFFFFFFF
]

{ #category : 'private' }
YDocument >> addRoot: aType named: aString [

	aType beRootOf: self named: aString.
	^ roots at: aString put: aType
]

{ #category : 'subdocuments' }
YDocument >> adoptSubdocument: aDocument [

	aDocument clientId: clientId.
	aDocument collectionId ifNil: [ aDocument collectionId: collectionId ].
	(subdocuments includes: aDocument) ifFalse: [ subdocuments add: aDocument ]
]

{ #category : 'observing' }
YDocument >> announcer [

	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'updates' }
YDocument >> apply: anUpdate origin: anObject [

	self
		transact: [ :current |
				current beRemote.
				anUpdate integrateIn: current ]
		origin: anObject
		isLocal: false
]

{ #category : 'updates' }
YDocument >> applyUpdate: aByteArray [
	"Take over the changes in an update in version 1 of the format. The updates of the other copies may come in any order, and more than once."

	self applyUpdate: aByteArray origin: nil
]

{ #category : 'updates' }
YDocument >> applyUpdate: aByteArray origin: anObject [

	self apply: (YUpdate fromBytes: aByteArray) origin: anObject
]

{ #category : 'updates' }
YDocument >> applyUpdateV2: aByteArray [
	"Take over the changes in an update in version 2 of the format."

	self applyUpdateV2: aByteArray origin: nil
]

{ #category : 'updates' }
YDocument >> applyUpdateV2: aByteArray origin: anObject [

	self apply: (YUpdate fromBytesV2: aByteArray) origin: anObject
]

{ #category : 'converting' }
YDocument >> asPlainValue [
	"Answer a dictionary from the names of my roots to what they hold."

	^ self critical: [ roots collect: [ :each | each asPlainValue ] ]
]

{ #category : 'updates' }
YDocument >> asUpdate [
	"Answer all of me as one update in version 1 of the format."

	^ self asUpdateSince: #[ 0 ]
]

{ #category : 'updates' }
YDocument >> asUpdateSince: vectorBytes [
	"Answer an update with what somebody with that state vector does not have. Deletions are always all in it, as a state vector tells nothing of them."

	^ self critical: [ self updateSince: vectorBytes with: YUpdateEncoderV1 ifWaiting: [ :update | update asBytes ] ]
]

{ #category : 'updates' }
YDocument >> asUpdateV2 [

	^ self asUpdateV2Since: #[ 0 ]
]

{ #category : 'updates' }
YDocument >> asUpdateV2Since: vectorBytes [

	^ self critical: [ self updateSince: vectorBytes with: YUpdateEncoderV2 ifWaiting: [ :update | update asBytesV2 ] ]
]

{ #category : 'subdocuments' }
YDocument >> asYjsContent [

	self checkHasNoPlace.
	^ YContentDocument document: self
]

{ #category : 'accessing' }
YDocument >> autoLoad [

	^ autoLoad
]

{ #category : 'accessing' }
YDocument >> autoLoad: aBoolean [
	"Tell whether every copy should load my content at once when I am in another document."

	autoLoad := aBoolean
]

{ #category : 'subdocuments' }
YDocument >> beSynced: aBoolean [
	"A provider tells that I am in step with what it connects me to, or not any more."

	isSynced := aBoolean.
	self tell: YDocumentSynced in: nil.
	(aBoolean and: [ isLoaded not ]) ifTrue: [
			isLoaded := true.
			self tell: YDocumentLoaded in: nil ]
]

{ #category : 'private' }
YDocument >> checkClientIdAfter: aTransaction [
	"Changes with my number that I did not make come from a copy that has the same one. Take another before both write something different under one name."

	aTransaction isLocal ifTrue: [ ^ self ].
	(aTransaction afterState clockOf: clientId) = (aTransaction beforeState clockOf: clientId) ifFalse: [ self renewClientId ]
]

{ #category : 'subdocuments' }
YDocument >> checkHasNoPlace [

	item ifNotNil: [ YError signal: 'This document stands in a document already. Make another one with the same guid.' ]
]

{ #category : 'private' }
YDocument >> checkSession [
	"An image that was saved with me in it can be started twice. Then there are two copies of me, and each needs a number of its own."

	session == Smalltalk session ifFalse: [ self renewClientId ]
]

{ #category : 'subdocuments' }
YDocument >> claimYjsPlaceIn: aSet [

	self checkHasNoPlace.
	(aSet includes: self) ifTrue: [ YError signal: 'A document can stand in one place only' ].
	aSet add: self
]

{ #category : 'accessing' }
YDocument >> clientId [
	"Answer the number that tells my changes from those of the other copies."

	^ clientId
]

{ #category : 'accessing' }
YDocument >> clientId: anInteger [
	"No other copy that changes the document may have the same number. Set it for tests, or when you know who has which."

	clientId := anInteger.
	session := Smalltalk session
]

{ #category : 'garbage' }
YDocument >> collectFilter: aBlock [
	"Throw away the content of a deleted item only when aBlock answers true for the item."

	collectFilter := aBlock
]

{ #category : 'garbage' }
YDocument >> collectGarbage [
	"Throw away now the content of everything that is deleted, for a document that did not do so until now."

	self transact: [ :current |
			| deleted |
			deleted := store deleteSet.
			current
				collectGarbageIn: deleted;
				joinDeletedIn: deleted ]
]

{ #category : 'accessing' }
YDocument >> collectionId [

	^ collectionId
]

{ #category : 'accessing' }
YDocument >> collectionId: aString [
	"Name a group of documents, for a provider that keeps them together."

	collectionId := aString
]

{ #category : 'garbage' }
YDocument >> collects: anItem [

	^ collectFilter isNil or: [ collectFilter value: anItem ]
]

{ #category : 'changing' }
YDocument >> critical: aBlock [
	"Evaluate aBlock while no other process changes me. A transaction does this by itself. A program that reads me needs it when another process, such as a connection, may change me at the same time."

	^ mutex critical: aBlock
]

{ #category : 'subdocuments' }
YDocument >> destroy [
	"I am not used any more. When I stand in another document, a new one with my name takes my place, whose content is not loaded."

	isDestroyed ifTrue: [ ^ self ].
	isDestroyed := true.
	subdocuments copy do: [ :each | each destroy ].
	item ifNotNil: [ self leaveItem ].
	self tell: YDocumentDestroyed in: nil.
	announcer := nil
]

{ #category : 'accessing' }
YDocument >> document [

	^ self
]

{ #category : 'subdocuments' }
YDocument >> dropSubdocument: aDocument [

	subdocuments remove: aDocument ifAbsent: [ ]
]

{ #category : 'private' }
YDocument >> endTransactionsFrom: anInteger [
	"Observers may begin transactions of their own. They are ended after the ones before them."

	| index ended |
	index := anInteger.
	[
		[ index <= pendingTransactions size ] whileTrue: [
				index := index + 1.
				(pendingTransactions at: index - 1) end ] ] ifCurtailed: [
			index <= pendingTransactions size
				ifTrue: [ self endTransactionsFrom: index ]
				ifFalse: [ pendingTransactions := OrderedCollection new ] ].
	pendingTransactions isEmpty ifTrue: [ ^ self ].
	ended := pendingTransactions.
	pendingTransactions := OrderedCollection new.
	self tell: YAllTransactionsCleaned in: ended first with: [ :event | event transactions: ended ]
]

{ #category : 'types' }
YDocument >> getArray: aString [

	^ self rootNamed: aString type: YArray
]

{ #category : 'types' }
YDocument >> getMap: aString [

	^ self rootNamed: aString type: YMap
]

{ #category : 'types' }
YDocument >> getText: aString [

	^ self rootNamed: aString type: YText
]

{ #category : 'types' }
YDocument >> getXmlElement: aString [

	^ self rootNamed: aString type: YXmlElement
]

{ #category : 'types' }
YDocument >> getXmlFragment: aString [

	^ self rootNamed: aString type: YXmlFragment
]

{ #category : 'types' }
YDocument >> getXmlText: aString [

	^ self rootNamed: aString type: YXmlText
]

{ #category : 'accessing' }
YDocument >> guid [
	"Answer the name of the document, which is the same in all copies. Only a document inside of another one needs it."

	^ guid
]

{ #category : 'accessing' }
YDocument >> guid: aString [
	"Give me my name before I am put into another document. From then on it is a part of that one, and the other copies would not hear of a new name."

	item ifNotNil: [ YError signal: 'A document that stands in another one keeps its name' ].
	guid := YValue keyFrom: aString
]

{ #category : 'changing' }
YDocument >> inTransaction: aBlock origin: anObject isLocal: aBoolean [

	transaction ifNotNil: [ ^ aBlock cull: transaction ].
	self checkSession.
	transaction := YTransaction on: self origin: anObject isLocal: aBoolean.
	pendingTransactions add: transaction.
	^ [
		  self tell: YTransactionStarted in: transaction.
		  aBlock cull: transaction ] ensure: [
			  | isFirst |
			  isFirst := transaction == pendingTransactions first.
			  transaction := nil.
			  isFirst ifTrue: [ self endTransactionsFrom: 1 ] ]
]

{ #category : 'initialization' }
YDocument >> initialize [

	super initialize.
	mutex := Mutex new.
	guid := UUID new asString.
	isCollecting := true.
	autoLoad := false.
	shouldLoad := true.
	isLoaded := isSynced := isDestroyed := false.
	roots := OrderedDictionary new.
	store := YStructStore new.
	pendingTransactions := OrderedCollection new.
	subdocuments := OrderedCollection new.
	self renewClientId
]

{ #category : 'garbage' }
YDocument >> isCollecting [
	"Answer whether deleted content is thrown away."

	^ isCollecting
]

{ #category : 'garbage' }
YDocument >> isCollecting: aBoolean [
	"Whoever wants to look at older states of the document has to keep what was deleted."

	isCollecting := aBoolean
]

{ #category : 'testing' }
YDocument >> isDestroyed [

	^ isDestroyed
]

{ #category : 'testing' }
YDocument >> isJoining [
	"Answer whether items that belong together become one at the end of a transaction."

	^ true
]

{ #category : 'testing' }
YDocument >> isLoaded [
	"Answer whether a provider brought my content."

	^ isLoaded
]

{ #category : 'testing' }
YDocument >> isSynced [
	"Answer whether I am in step with the server or the file that a provider connects me to."

	^ isSynced
]

{ #category : 'testing' }
YDocument >> isWaiting [
	"Answer whether an update came that needs another one first."

	^ store isWaiting
]

{ #category : 'accessing' }
YDocument >> item [

	^ item
]

{ #category : 'accessing' }
YDocument >> item: anItem [

	item := anItem
]

{ #category : 'private' }
YDocument >> leaveItem [

	| place successor |
	place := item.
	item := nil.
	place content isDocument ifFalse: [ ^ self ].
	successor := place content renewDocument.
	successor item: place.
	place parent transact: [ :current |
			place isDeleted ifFalse: [ current addSubdocument: successor ].
			current removeSubdocument: self ]
]

{ #category : 'subdocuments' }
YDocument >> load [
	"Ask whoever provides documents for my content, when I stand in another document."

	(item isNotNil and: [ shouldLoad not ]) ifTrue: [ item parent transact: [ :current | current loadSubdocument: self ] ].
	shouldLoad := true
]

{ #category : 'testing' }
YDocument >> mayKeepDeleted [
	"Answer whether I may keep the content of something that is deleted from now on. A filter decides it for each item, and so does whoever hears of the end of a transaction, such as a YUndoManager."

	| event |
	(isCollecting not or: [ collectFilter isNotNil ]) ifTrue: [ ^ true ].
	announcer ifNil: [ ^ false ].
	event := YTransactionEnded document: self transaction: nil.
	^ (announcer subscriptions subscriptionsHandling: event) isNotEmpty
]

{ #category : 'accessing' }
YDocument >> meta [

	^ meta
]

{ #category : 'accessing' }
YDocument >> meta: aValue [
	"Tell the other copies something about me when I am put into another document."

	meta := aValue
]

{ #category : 'subdocuments' }
YDocument >> options [
	"Answer what another copy needs to know to make a document like me, in the order in which Yjs writes it."

	| options |
	options := OrderedDictionary new.
	isCollecting ifFalse: [ options at: 'gc' put: false ].
	autoLoad ifTrue: [ options at: 'autoLoad' put: true ].
	meta ifNotNil: [ options at: 'meta' put: (YValue from: meta) ].
	^ options
]

{ #category : 'printing' }
YDocument >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	roots keys do: [ :each | aStream print: each ] separatedBy: [ aStream space ].
	aStream nextPut: $)
]

{ #category : 'printing' }
YDocument >> printPlainOn: aStream [

	aStream nextPutAll: '[object Object]'
]

{ #category : 'private' }
YDocument >> renewClientId [

	self clientId: self class newClientId
]

{ #category : 'types' }
YDocument >> rootNamed: aString [
	"Answer the root type with this name. When nobody told what kind it is, it is a YType, and only holds what others put there."

	^ roots at: aString ifAbsent: [
			  | name |
			  name := YValue keyFrom: aString.
			  roots at: name ifAbsent: [ self addRoot: YType new named: name ] ]
]

{ #category : 'types' }
YDocument >> rootNamed: aString type: aClass [
	"Answer the root type with this name and of this kind."

	| root name |
	root := roots at: aString ifAbsent: [
			        name := YValue keyFrom: aString.
			        roots at: name ifAbsent: [ ^ self addRoot: aClass new named: name ] ].
	root class == aClass ifTrue: [ ^ root ].
	root class == YType ifFalse: [
		YError signal:
			(String streamContents: [ :stream | stream << 'The root ' << aString printString << ' is a ' << root class name ]) ].
	^ roots at: root name put: (aClass new
			   takeOver: root;
			   yourself)
]

{ #category : 'accessing' }
YDocument >> roots [
	"Answer a dictionary from the names to my root types."

	^ roots
]

{ #category : 'initialization' }
YDocument >> setGuid: aString options: aDictionary [

	self guid: aString.
	isCollecting := (aDictionary at: 'gc' ifAbsent: [ true ]) ~= false.
	autoLoad := (aDictionary at: 'autoLoad' ifAbsent: [ false ]) = true.
	meta := aDictionary at: 'meta' ifAbsent: [ nil ].
	shouldLoad := autoLoad or: [ (aDictionary at: 'shouldLoad' ifAbsent: [ false ]) = true ]
]

{ #category : 'accessing' }
YDocument >> shouldLoad [

	^ shouldLoad
]

{ #category : 'accessing' }
YDocument >> shouldLoad: aBoolean [

	shouldLoad := aBoolean
]

{ #category : 'updates' }
YDocument >> stateVector [
	"Answer a YStateVector that tells which changes I have."

	^ self critical: [ store stateVector ]
]

{ #category : 'updates' }
YDocument >> stateVectorBytes [
	"Answer my state vector as bytes to send. Whoever has the document answers with asUpdateSince:."

	^ self stateVector asBytes
]

{ #category : 'observing' }
YDocument >> stopTelling: anObject [
	"End the subscriptions of anObject."

	announcer ifNotNil: [ announcer unsubscribe: anObject ]
]

{ #category : 'accessing' }
YDocument >> store [
	"Answer the YStructStore with everything that ever was in me."

	^ store
]

{ #category : 'accessing' }
YDocument >> subdocuments [

	^ subdocuments
]

{ #category : 'observing' }
YDocument >> tell: anEventClass in: aTransaction [

	self tell: anEventClass in: aTransaction with: [ :event |  ]
]

{ #category : 'observing' }
YDocument >> tell: anEventClass in: aTransaction with: aBlock [
	"Announce an event, which aBlock completes. When nobody listens there is none."

	| event |
	announcer ifNil: [ ^ self ].
	event := anEventClass document: self transaction: aTransaction.
	(announcer subscriptions subscriptionsHandling: event) ifEmpty: [ ^ self ].
	aBlock value: event.
	announcer announce: event
]

{ #category : 'changing' }
YDocument >> transact: aBlock [
	"Do the changes in aBlock as one. Within a transaction, aBlock becomes a part of it. Answer what aBlock answers.
	An error in aBlock does not undo what it changed before."

	^ self transact: aBlock origin: nil
]

{ #category : 'changing' }
YDocument >> transact: aBlock origin: anObject [
	"anObject tells observers where the changes come from."

	^ self transact: aBlock origin: anObject isLocal: true
]

{ #category : 'changing' }
YDocument >> transact: aBlock origin: anObject isLocal: aBoolean [

	^ self critical: [ self inTransaction: aBlock origin: anObject isLocal: aBoolean ]
]

{ #category : 'private' }
YDocument >> updateSince: vectorBytes with: encoderClass ifWaiting: aBlock [
	"What waits for another update goes along: whoever gets it may have that one."

	| vector bytes parts |
	vector := YStateVector fromBytes: vectorBytes.
	bytes := encoderClass streamContents: [ :encoder |
			         store writeStructsOn: encoder since: vector.
			         store deleteSet writeOn: encoder ].
	store isWaiting ifFalse: [ ^ bytes ].
	parts := OrderedCollection with: (YUpdate readFrom: (encoderClass decoderClass on: bytes)).
	store pendingParts do: [ :each | parts add: (each since: vector) ].
	^ aBlock value: (YUpdate merged: parts)
]

{ #category : 'updates' }
YDocument >> waitingUpdate [
	"Answer an update in version 1 of the format with what came before something that it needs, or nil when nothing waits. A YDocumentUpdated tells of it only when what it needs has come, so whoever keeps the updates has to keep this one too."

	^ self critical: [ store isWaiting ifTrue: [ (YUpdate merged: store pendingParts) asBytes ] ]
]

{ #category : 'observing' }
YDocument >> when: anEventClass do: aBlock [
	"Evaluate aBlock with each YDocumentEvent of a class. Answer the subscription, which stops with `unregister`."

	^ self when: anEventClass do: aBlock for: aBlock receiver
]

{ #category : 'observing' }
YDocument >> when: anEventClass do: aBlock for: anObject [
	"The subscription belongs to anObject, which ends it with stopTelling:."

	^ self announcer when: anEventClass do: aBlock for: anObject
]

{ #category : 'observing' }
YDocument >> whenUpdatedDo: aBlock [
	"Evaluate aBlock with a YDocumentUpdated after each transaction that changed something. Its `update` is what to send to the other copies."

	^ self when: YDocumentUpdated do: aBlock
]

{ #category : 'observing' }
YDocument >> whenUpdatedDo: aBlock for: anObject [
	"The subscription belongs to anObject, which ends it with stopTelling:."

	^ self when: YDocumentUpdated do: aBlock for: anObject
]

{ #category : 'observing' }
YDocument >> whenUpdatedV2Do: aBlock [

	^ self when: YDocumentUpdatedV2 do: aBlock
]
