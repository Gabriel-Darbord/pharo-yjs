"
I tell under which label the text of a document was written and removed. The labels are data of the document, so a copy that comes later can read them too.

```smalltalk
| document text people id |
document := YDocument new.
text := document getText: 'text'.
people := YPermanentUserData on: document.
people mapTo: 'user a'.
text add: 'Hello'.
id := YId client: document clientId clock: (document stateVector clockOf: document clientId) - 1.
text removeAt: 5.
people labelOfClient: document clientId. ""'user a'""
people labelOfDeleted: id. ""'user a'""
people stop
```

Making me only reads. `mapTo:` and `map:to:` begin to write: which clients belong to the label, and which elements this copy deletes from now on. What others delete is theirs to record.

A label is what somebody wrote into the document, and no proof of who it was. It can be missing, and it can be there twice:

- `labelOfClient:` and `labelOfDeleted:` answer one label or nil, the same one that Yjs answers. When there are several, the order in which they arrived decides, and two copies with the same content can differ.
- `labelsOfClient:` and `labelsOfDeleted:` answer all of them.

A deletion is recorded in a transaction of its own, right after the one that deleted. Yjs waits for a timer instead. `deferWrites` keeps what is to be written until somebody sends `settle`.

Send me stop when I am not needed any more. Then I write nothing, not even what was waiting, and what I know stays readable.

When two copies use a new label at the same time, one of the two records wins, and the deletions in the other one lose their label, as in Yjs. Bring the document first, then map.

Reference: `PermanentUserData.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns). Yjs calls it an experiment.
"
Class {
	#name : 'YPermanentUserData',
	#superclass : 'Object',
	#instVars : [
		'document',
		'users',
		'clients',
		'records',
		'mappings',
		'pending',
		'isDeferring',
		'isStopped'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YPermanentUserData class >> on: aDocument [
	"Read the labels where Yjs keeps them when nothing else is said."

	^ self on: aDocument users: (aDocument getMap: self usersName)
]

{ #category : 'instance creation' }
YPermanentUserData class >> on: aDocument users: aMap [
	"Read the labels in aMap, which belongs to aDocument. All copies must agree on the place."

	^ self new setDocument: aDocument users: aMap
]

{ #category : 'accessing' }
YPermanentUserData class >> usersName [

	^ 'users'
]

{ #category : 'accessing' }
YPermanentUserData >> clientsOf: aString [
	"Answer the clients that belong to the label. One of them can have another label too: see labelsOfClient:."

	^ document critical: [
			  (self isThere: aString)
				  ifTrue: [ clients keys asArray select: [ :each | (clients at: each) includes: aString ] ]
				  ifFalse: [ #(  ) ] ]
]

{ #category : 'recording' }
YPermanentUserData >> deferWrites [
	"Write only when somebody sends settle. A program that ends before leaves deletions without a label."

	isDeferring := true
]

{ #category : 'accessing' }
YPermanentUserData >> deletionsOf: aString [
	"Answer a YDeleteSet with all that was recorded under the label."

	^ document critical: [
			  (self isThere: aString)
				  ifTrue: [ (records at: aString) deleted copy ]
				  ifFalse: [ YDeleteSet new ] ]
]

{ #category : 'accessing' }
YPermanentUserData >> document [

	^ document
]

{ #category : 'private - writing' }
YPermanentUserData >> followClientOf: aMapping [

	| client |
	client := document clientId.
	(aMapping client isNil or: [ aMapping client = client ]) ifTrue: [ ^ self ].
	aMapping client: client.
	self later: [ self write: [ aMapping record addClient: client ] ]
]

{ #category : 'private - writing' }
YPermanentUserData >> followRecordOf: aMapping [
	"When my record was replaced, write into the new one what I know about the label. There is no other way in Yjs to join the two."

	| record |
	record := records at: aMapping label.
	(record isGone or: [ record map == aMapping record map ]) ifTrue: [ ^ self ].
	aMapping record: record.
	self write: [
			clients keysAndValuesDo: [ :client :labels | labels last = aMapping label ifTrue: [ record addClient: client ] ].
			record addDeletions: (self deletionsOf: aMapping label).
			aMapping writeMissed ]
]

{ #category : 'private - reading' }
YPermanentUserData >> forget: aString [
	"The label is not in the document any more. What I know stays for the moment when it comes back, and until then nobody hears of it."

	records at: aString ifPresent: [ :record | record beGone ]
]

{ #category : 'initialization' }
YPermanentUserData >> initialize [

	super initialize.
	clients := OrderedDictionary new.
	records := OrderedDictionary new.
	mappings := OrderedDictionary new.
	pending := OrderedCollection new.
	isDeferring := isStopped := false
]

{ #category : 'testing' }
YPermanentUserData >> isSettled [
	"Answer whether nothing waits to be written."

	^ pending isEmpty
]

{ #category : 'testing' }
YPermanentUserData >> isStopped [

	^ isStopped
]

{ #category : 'private - reading' }
YPermanentUserData >> isThere: aString [

	^ (records at: aString ifAbsent: [ ^ false ]) isGone not
]

{ #category : 'asking' }
YPermanentUserData >> labelOfClient: anInteger [
	"Answer the label that Yjs answers, or nil. When a client has several, it is the one that arrived last."

	^ (self labelsOfClient: anInteger) ifEmpty: [ nil ] ifNotEmpty: [ :labels | labels last ]
]

{ #category : 'asking' }
YPermanentUserData >> labelOfDeleted: anId [
	"Answer the label that Yjs answers, or nil. When several deleted the element, it is the one that arrived first."

	^ (self labelsOfDeleted: anId) ifEmpty: [ nil ] ifNotEmpty: [ :labels | labels first ]
]

{ #category : 'accessing' }
YPermanentUserData >> labels [
	"Answer the labels that the document has, in the order in which they arrived here."

	^ document critical: [ Array streamContents: [ :stream | self liveRecordsDo: [ :label :record | stream nextPut: label ] ] ]
]

{ #category : 'asking' }
YPermanentUserData >> labelsOfClient: anInteger [
	"Answer all labels of the client. When there are several, somebody made a mistake, or claims to be somebody else."

	^ document critical: [ (clients at: anInteger ifAbsent: [ #(  ) ]) asArray select: [ :each | self isThere: each ] ]
]

{ #category : 'asking' }
YPermanentUserData >> labelsOfDeleted: anId [
	"Answer all labels under which a deletion of the element is recorded. Two people can delete the same thing before they hear of each other. When there is none, the element is there, or nobody recorded who deleted it."

	^ document critical: [
			  Array streamContents: [ :stream |
					  self liveRecordsDo: [ :label :record |
						  (record deleted includesClient: anId client clock: anId clock) ifTrue: [ stream nextPut: label ] ] ] ]
]

{ #category : 'asking' }
YPermanentUserData >> labelsOfDeleted: anId length: anInteger do: aBlock [
	"The elements from anId on can be deleted by different people. Evaluate aBlock for each part of them with its first clock, its length and an Array of labels."

	document critical: [
			| endClock found clocks |
			endClock := anId clock + anInteger.
			found := OrderedCollection new.
			clocks := Set with: anId clock with: endClock.
			self liveRecordsDo: [ :label :record |
					record deleted
						rangesOf: anId client
						from: anId clock
						to: endClock
						do: [ :range |
								found add: label -> range.
								clocks
									add: range clock;
									add: range endClock ] ].
			clocks sorted overlappingPairsDo: [ :start :end |
					| labels |
					labels := found
						          select: [ :each | each value clock <= start and: [ start < each value endClock ] ]
						          thenCollect: [ :each | each key ].
					aBlock value: start value: end - start value: labels asArray ] ]
]

{ #category : 'private - writing' }
YPermanentUserData >> later: aBlock [

	pending add: aBlock
]

{ #category : 'private - reading' }
YPermanentUserData >> liveRecordsDo: aBlock [
	"Evaluate aBlock with each label that the document has, and with its record."

	records keysAndValuesDo: [ :label :record | record isGone ifFalse: [ aBlock value: label value: record ] ]
]

{ #category : 'writing' }
YPermanentUserData >> map: anInteger to: aString [
	"Tell the other copies that the client belongs to the label, and record under it what this copy deletes from now on."

	self map: anInteger to: aString filter: [ true ]
]

{ #category : 'writing' }
YPermanentUserData >> map: anInteger to: aString filter: aBlock [
	"aBlock gets a YTransaction and its YDeleteSet, and answers whether they are recorded."

	self mapping: anInteger to: aString filter: aBlock
]

{ #category : 'writing' }
YPermanentUserData >> mapTo: aString [
	"Record under this label who I am and what I delete from now on. When my document takes another number, that one is mapped too: an image that was saved can be started twice."

	self mapTo: aString filter: [ true ]
]

{ #category : 'writing' }
YPermanentUserData >> mapTo: aString filter: aBlock [
	"aBlock gets a YTransaction and its YDeleteSet, and answers whether they are recorded."

	(self mapping: document clientId to: aString filter: aBlock) client: document clientId
]

{ #category : 'private - writing' }
YPermanentUserData >> mapping: anInteger to: aString filter: aBlock [
	"A label has one mapping, so that a deletion is recorded only once however many clients the label has."

	^ document critical: [
			  | mapping |
			  isStopped ifTrue: [ YError signal: 'I was stopped. Make another one.' ].
			  mapping := mappings at: aString ifAbsent: [ YUserMapping new label: aString ].
			  mapping filter: aBlock.
			  self write: [
					  | record |
					  record := self recordAt: aString.
					  mapping
						  record: record;
						  writeMissed.
					  (record clients includes: anInteger) ifFalse: [ record addClient: anInteger ] ].
			  mappings ifEmpty: [ self watchDocument ].
			  mappings at: aString put: mapping ]
]

{ #category : 'private - reading' }
YPermanentUserData >> noteChange: anEvent [
	"A record can be replaced by one that somebody else wrote at the same time. An observer before me may have stopped me."

	isStopped ifTrue: [ ^ self ].
	anEvent changedKeys do: [ :each | self readRecordAt: each ].
	mappings do: [ :each | self later: [ self followRecordOf: each ] ]
]

{ #category : 'private - reading' }
YPermanentUserData >> noteClients: aCollection of: aString [
	"The label that came last stands at the end."

	aCollection do: [ :each |
			| labels |
			labels := clients at: each ifAbsentPut: [ OrderedCollection new: 1 ].
			labels
				remove: aString ifAbsent: [ ];
				add: aString ]
]

{ #category : 'private - writing' }
YPermanentUserData >> noteTransaction: aTransaction [
	"What arrived from others is recorded by them."

	mappings do: [ :each |
			self followClientOf: each.
			(aTransaction isLocal not or: [ aTransaction deleteSet isEmpty ]) ifFalse: [
				self later: [ self record: aTransaction in: each ] ] ]
]

{ #category : 'private - reading' }
YPermanentUserData >> readRecordAt: aString [
	"The clients of a record that was replaced keep their label and its deletions do not, as in Yjs."

	| record |
	records at: aString ifPresent: [ :old | old stopTelling: self ].
	record := (YUserRecord from: (users at: aString ifAbsent: [ nil ])) ifNil: [ ^ self forget: aString ].
	records at: aString put: record.
	record noteDeletions: record deleteSets.
	self noteClients: record clients of: aString.
	record
		whenDeletionsAddedDo: [ :sets | record noteDeletions: sets ] for: self;
		whenClientsAddedDo: [ :numbers | self noteClients: numbers of: aString ] for: self
]

{ #category : 'private - writing' }
YPermanentUserData >> record: aTransaction in: aMapping [
	"The record that I write into may be gone. When there is another one already, what follows it waits, and this comes after it: Yjs fails then, and the deletion has no label there. The filter can stop me."

	| record |
	record := records at: aMapping label.
	(record isGone not and: [ record map ~~ aMapping record map ]) ifTrue: [
		^ self later: [ self record: aTransaction in: aMapping ] ].
	((aMapping accepts: aTransaction) and: [ isStopped not ]) ifFalse: [ ^ self ].
	record isGone
		ifTrue: [ aMapping miss: aTransaction deleteSet ]
		ifFalse: [ self write: [ aMapping record addDeletions: aTransaction deleteSet ] ]
]

{ #category : 'private - writing' }
YPermanentUserData >> recordAt: aString [
	"Answer the record for the label. Something else that stands there is not replaced."

	^ (YUserRecord from: (users at: aString ifAbsentPut: [ YUserRecord newMap ])) ifNil: [
		  YError signal: 'There is something else than a label at ' , aString printString ]
]

{ #category : 'initialization' }
YPermanentUserData >> setDocument: aDocument users: aMap [

	document := aDocument.
	users := aMap.
	document critical: [
			users whenChangedDo: [ :event | self noteChange: event ] for: self.
			users keysDo: [ :each | self readRecordAt: each ] ]
]

{ #category : 'recording' }
YPermanentUserData >> settle [
	"Write what waits, and what comes to wait because of it."

	document critical: [ [ pending isEmpty ] whileFalse: [ pending removeFirst value ] ]
]

{ #category : 'recording' }
YPermanentUserData >> stop [
	"End all my subscriptions, and drop what waits. Send settle before if it is to be written."

	document critical: [
			isStopped := true.
			document stopTelling: self.
			users stopTelling: self.
			records do: [ :each | each stopTelling: self ].
			mappings removeAll.
			pending removeAll ]
]

{ #category : 'accessing' }
YPermanentUserData >> users [
	"Answer the YMap that holds the labels."

	^ users
]

{ #category : 'private - writing' }
YPermanentUserData >> watchDocument [

	document
		when: YTransactionCleaned do: [ :event | self noteTransaction: event transaction ] for: self;
		when: YAllTransactionsCleaned do: [ isDeferring ifFalse: [ self settle ] ] for: self
]

{ #category : 'private - writing' }
YPermanentUserData >> write: aBlock [
	"I am the origin, so that a YUndoManager does not take it back."

	document transact: aBlock origin: self
]
