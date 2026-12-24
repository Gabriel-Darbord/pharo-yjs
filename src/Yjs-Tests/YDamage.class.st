"
I am the stranger who sends bad bytes. I take good updates, damage them at random, and give them to documents.

A result is good when the library signals a YError, or when the document can still be read, written and copied. Every other error is a bug, and so is an update that takes longer than `limit`.

```smalltalk
(YDamage seed: 1) run: 100
```

This answers how many updates gave a document and how many an error. The first bad result is signalled with its bytes.
"
Class {
	#name : 'YDamage',
	#superclass : 'Object',
	#instVars : [
		'random',
		'samples',
		'counts'
	],
	#category : 'Yjs-Tests-Whole library',
	#package : 'Yjs-Tests',
	#tag : 'Whole library'
}

{ #category : 'instance creation' }
YDamage class >> seed: anInteger [

	^ self new setSeed: anInteger
]

{ #category : 'running' }
YDamage >> check: aByteArray isV2: aBoolean [

	| outcome time |
	time := [
		        outcome := [
			                   self use: aByteArray isV2: aBoolean.
			                   #document ]
			                   on: Error
			                   do: [ :error |
					                   (error isKindOf: YError) ifFalse: [ self fail: aByteArray because: error description ].
					                   error return: #error ] ] timeToRun asMilliSeconds.
	time > self limit ifTrue: [
		self fail: aByteArray because: (String streamContents: [ :stream | stream << 'it took ' << time printString << ' ms' ]) ].
	counts at: #slowest put: ((counts at: #slowest) max: time).
	counts at: outcome put: (counts at: outcome ifAbsent: [ 0 ]) + 1
]

{ #category : 'running' }
YDamage >> checkContentOf: aDocument after: aBlock [
	"Whatever aBlock did, the document can be read and changed, and a copy of it is the same.

	The change is made by a new client, because the damaged update can say that later elements of the present one are deleted. A document that waits is only read: when an update contradicts what is known, a copy may find what the document waits for. Yjs does the same."

	aBlock ensure: [
			| copy |
			aDocument clientId: 4000000001.
			(aDocument getMap: 'more') at: 'key' put: 1.
			copy := YDocument new
				        isCollecting: aDocument isCollecting;
				        yourself.
			copy applyUpdate: aDocument asUpdate.
			aDocument asPlainValue.
			copy asPlainValue.
			(aDocument isWaiting or: [ (YSnapshot of: copy) = (YSnapshot of: aDocument) ]) ifFalse: [
				Error signal: 'The copy is not the same' ] ]
]

{ #category : 'accessing' }
YDamage >> counts [

	^ counts
]

{ #category : 'damaging' }
YDamage >> damaged: aByteArray [
	"Answer a copy with one to three injuries, and mostly with one."

	| bytes |
	bytes := aByteArray copy.
	(#( 1 1 1 1 2 3 ) atRandom: random) timesRepeat: [ bytes := self injured: bytes ].
	^ bytes
]

{ #category : 'initialization' }
YDamage >> documentOfText [

	| document text |
	document := YDocument new
		            clientId: 300;
		            yourself.
	text := document getText: 'text'.
	text add: (String streamContents: [ :stream | stream << 'Hello ' << (String with: (Character value: 16r1F600)) << ' world' ]).
	text
		format: {
				('bold' -> true).
				('link' -> { ('href' -> 'x') } asDictionary) } asDictionary
		from: 3
		to: 9.
	text insert: { ('image' -> 'y') } asDictionary at: 4.
	text removeFrom: 2 to: 3.
	^ document
]

{ #category : 'initialization' }
YDamage >> documentOfTypes [

	| document element |
	document := YDocument new
		            clientId: 7;
		            yourself.
	(document getMap: 'map')
		at: 'number' put: 1;
		at: 'float' put: 1.5;
		at: 'big' put: 2 ** 60;
		at: 'object' put: { ('a' -> #( 1 nil true )) } asDictionary;
		at: 'bytes' put: #[ 1 2 3 ];
		at: 'nested' put: (YMap withAll: { ('x' -> YArray new) } asDictionary);
		at: 'document' put: (YDocument guid: 'inner' options: { ('meta' -> 1) } asDictionary).
	(document getArray: 'list')
		addAll: #( 1 2 'three' );
		removeAt: 2.
	element := (document getXmlFragment: 'xml') add: (YXmlElement named: 'p').
	element attributeAt: 'class' put: 'wide'.
	element
		add: (YXmlText from: 'text');
		add: (YXmlHook named: 'hook').
	^ document
]

{ #category : 'initialization' }
YDamage >> documentWithHistory [
	"Changes of two clients, one of which waits for a change that never comes."

	| document other updates |
	document := YDocument new
		            clientId: 1;
		            isCollecting: false;
		            yourself.
	other := YDocument new
		         clientId: 2;
		         yourself.
	(document getText: 'text') add: 'abc'.
	other applyUpdate: document asUpdate.
	updates := OrderedCollection new.
	other whenUpdatedDo: [ :event | updates add: event update ].
	(other getText: 'text')
		insert: 'x' at: 2;
		insert: 'y' at: 3;
		insert: 'z' at: 1;
		removeAt: 3.
	(document getText: 'text') removeFrom: 1 to: 2.
	document
		applyUpdate: updates first;
		applyUpdate: updates third;
		applyUpdate: updates last.
	^ document
]

{ #category : 'running' }
YDamage >> fail: aByteArray because: aString [

	self error: (String streamContents: [ :stream | stream << aString << ': ' << aByteArray printString ])
]

{ #category : 'damaging' }
YDamage >> hugeNumber [
	"Answer a length or a clock that is far too big, as the format writes it."

	| size |
	size := random nextInteger: 9.
	^ (ByteArray new: size withAll: 255) copyWith: (random nextInteger: 128) - 1
]

{ #category : 'initialization' }
YDamage >> initialize [

	super initialize.
	counts := Dictionary new.
	samples := self sampleDocuments flatCollect: [ :each | self samplesOf: each ]
]

{ #category : 'damaging' }
YDamage >> injured: aByteArray [

	| index kind |
	aByteArray isEmpty ifTrue: [ ^ #[ 255 ] ].
	index := random nextInteger: aByteArray size.
	kind := random nextInteger: 7.
	kind = 1 ifTrue: [
			^ aByteArray copy
				  at: index put: (random nextInteger: 256) - 1;
				  yourself ].
	kind = 2 ifTrue: [
			^ aByteArray copy
				  at: index put: ((aByteArray at: index) bitXor: (1 bitShift: (random nextInteger: 8) - 1));
				  yourself ].
	kind = 3 ifTrue: [ ^ aByteArray first: index - 1 ].
	kind = 4 ifTrue: [ ^ aByteArray copyReplaceFrom: index to: index with: #[  ] ].
	kind = 5 ifTrue: [ ^ aByteArray copyReplaceFrom: index to: index with: self hugeNumber ].
	kind = 6 ifTrue: [ ^ aByteArray copyReplaceFrom: index to: index - 1 with: (self pieceOf: aByteArray) ].
	^ aByteArray copyReplaceFrom: index to: index with: (self pieceOf: (samples atRandom: random) value)
]

{ #category : 'accessing' }
YDamage >> limit [
	"Answer how many milliseconds one update may take."

	^ 5000
]

{ #category : 'damaging' }
YDamage >> pieceOf: aByteArray [

	| start |
	start := random nextInteger: aByteArray size.
	^ aByteArray copyFrom: start to: (aByteArray size min: start + (random nextInteger: 12))
]

{ #category : 'running' }
YDamage >> run: anInteger [
	"Give so many damaged updates to documents. Answer how many gave a document and how many an error, the milliseconds of the slowest, and by how many bytes the memory of the image grew."

	| before |
	before := Smalltalk vm memorySize.
	counts
		at: #slowest put: 0;
		at: #memory put: 0.
	anInteger timesRepeat: [
			| sample |
			sample := samples atRandom: random.
			self check: (self damaged: sample value) isV2: sample key.
			counts at: #memory put: ((counts at: #memory) max: Smalltalk vm memorySize - before) ].
	^ counts
]

{ #category : 'initialization' }
YDamage >> sampleDocuments [

	^ {
		  self documentOfTypes.
		  self documentOfText.
		  self documentWithHistory }
]

{ #category : 'initialization' }
YDamage >> samplesOf: aDocument [
	"Answer associations: whether an update is in version 2, and its bytes."

	| vector |
	vector := (YDocument fromUpdate: aDocument asUpdate) stateVectorBytes.
	^ {
		  (false -> aDocument asUpdate).
		  (true -> aDocument asUpdateV2).
		  (false -> (YUpdate merge: {
				    aDocument asUpdate.
				    YDocument new asUpdate })).
		  (false -> (aDocument asUpdateSince: vector)) }
]

{ #category : 'initialization' }
YDamage >> setSeed: anInteger [

	random := Random seed: anInteger
]

{ #category : 'running' }
YDamage >> use: aByteArray isV2: aBoolean [
	"Read the bytes with an empty document and with one that has content, and work with the update alone."

	| full |
	full := self sampleDocuments atRandom: random.
	{
		YDocument new.
		full } do: [ :document |
			self checkContentOf: document after: [
					aBoolean
						ifTrue: [ document applyUpdateV2: aByteArray ]
						ifFalse: [ document applyUpdate: aByteArray ] ] ].
	aBoolean
		ifTrue: [
				YUpdate version1Of: (YUpdate mergeV2: {
							 aByteArray.
							 full asUpdateV2 }) ]
		ifFalse: [
				YUpdate version2Of: (YUpdate merge: {
							 aByteArray.
							 full asUpdate }) ]
]
