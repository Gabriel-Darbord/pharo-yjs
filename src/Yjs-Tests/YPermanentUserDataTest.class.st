"
I test the labels that tell who wrote and removed something, between two people who work offline. `judge/authors.mjs` checks the same cases with the unmodified Yjs.
"
Class {
	#name : 'YPermanentUserDataTest',
	#superclass : 'TestCase',
	#instVars : [
		'documents',
		'people'
	],
	#category : 'Yjs-Tests-Whole library',
	#package : 'Yjs-Tests',
	#tag : 'Whole library'
}

{ #category : 'accessing' }
YPermanentUserDataTest >> clockOf: anInteger [
	"Answer the clock that the next element of this client gets."

	^ (documents at: anInteger) stateVector clockOf: anInteger
]

{ #category : 'running' }
YPermanentUserDataTest >> connectWithLabels: aCollection [
	"Client 1 has the first label and client 2 the second. Nothing is exchanged yet."

	documents := (1 to: 2) collect: [ :each | self newDocument: each ].
	people := documents collect: [ :each | YPermanentUserData on: each ].
	people with: aCollection do: [ :each :label | each mapTo: label ]
]

{ #category : 'running' }
YPermanentUserDataTest >> exchange [
	"Both send what the other one does not have."

	self sendFrom: 1 to: 2.
	self sendFrom: 2 to: 1
]

{ #category : 'accessing' }
YPermanentUserDataTest >> labelsIn: aPermanentUserData client: anInteger from: aClock length: aLength [
	"Answer who deleted each of the elements."

	^ (aClock to: aClock + aLength - 1) asArray collect: [ :each |
		  aPermanentUserData labelOfDeleted: (YId client: anInteger clock: each) ]
]

{ #category : 'running' }
YPermanentUserDataTest >> lateDocument [
	"Answer a copy that knows only the saved bytes."

	^ (self newDocument: 3)
		  applyUpdate: documents first asUpdate;
		  yourself
]

{ #category : 'running' }
YPermanentUserDataTest >> newDocument: anInteger [

	^ YDocument new
		  clientId: anInteger;
		  yourself
]

{ #category : 'accessing' }
YPermanentUserDataTest >> recordOf: aString in: aDocument [

	^ (aDocument getMap: 'users') asPlainValue at: aString
]

{ #category : 'running' }
YPermanentUserDataTest >> sendFrom: anInteger to: anotherInteger [

	| receiver |
	receiver := documents at: anotherInteger.
	receiver applyUpdate: ((documents at: anInteger) asUpdateSince: receiver stateVectorBytes) origin: 'network'
]

{ #category : 'running' }
YPermanentUserDataTest >> setUp [

	super setUp.
	self connectWithLabels: #( 'user a' 'user b' )
]

{ #category : 'accessing' }
YPermanentUserDataTest >> subscriptionsIn: aDocument [
	"Answer how many there are in the document and in the types of the records."

	| users |
	users := aDocument getMap: 'users'.
	^ {
		  aDocument.
		  users } , (users values flatCollect: [ :each | each values ]) sumNumbers: [ :each | each announcer numberOfSubscriptions ]
]

{ #category : 'tests' }
YPermanentUserDataTest >> testAttachAndDetachAgainAndAgain [
	"The label is written once, and no subscription stays."

	| document before |
	document := documents first.
	people first stop.
	before := document asUpdate.
	10 timesRepeat: [
			| again |
			again := YPermanentUserData on: document.
			again mapTo: 'user a'.
			self deny: (self subscriptionsIn: document) equals: 0.
			again stop.
			self assert: again isSettled ].
	self assert: (self subscriptionsIn: document) equals: 0.
	self assert: document asUpdate equals: before
]

{ #category : 'tests' }
YPermanentUserDataTest >> testClientsThatArriveTogether [
	"Two clients took the label at the same time. They keep the order that the record has, as in Yjs, because the next record gets them in this order."

	| reader others |
	self connectWithLabels: #( 'user c' 'user c' ).
	reader := documents first.
	others := #( 9 5 ) collect: [ :each |
			          | document |
			          document := self newDocument: each.
			          document applyUpdate: reader asUpdate.
			          (YPermanentUserData on: document) mapTo: 'user c'.
			          document ].
	others first applyUpdate: others last asUpdate.
	reader applyUpdate: others first asUpdate.
	self assert: ((self recordOf: 'user c' in: reader) at: 'ids') asArray equals: #( 1 5 9 ).
	self assert: (people first clientsOf: 'user c') equals: #( 1 5 9 )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testDamagedData [
	"Others can write anything there."

	| users record |
	users := documents first getMap: 'users'.
	users at: 'broken' put: 'no record'.
	users at: 'empty' put: YMap new.
	record := users at: 'half' put: YUserRecord newMap.
	(record at: 'ids') addAll: { 'no number'. 5. nil }.
	(record at: 'ds') addAll: {
			#[ 1 1 1 0 ].
			#[ 1 200 ].
			#[  ].
			'no bytes'.
			#[ 1 9 1 4 2 ] }.
	self assert: people first labels equals: #( 'user a' 'half' ).
	self assert: (people first clientsOf: 'half') equals: #( 5 ).
	self
		assert: (self
				 labelsIn: people first
				 client: 9
				 from: 3
				 length: 4)
		equals: #( nil 'half' 'half' nil ).
	self assert: (YPermanentUserData on: documents first) labels equals: #( 'user a' 'half' ).
	self should: [ people first map: 1 to: 'broken' ] raise: YError
]

{ #category : 'tests' }
YPermanentUserDataTest >> testDeferredWrites [

	| clock |
	people first deferWrites.
	clock := self clockOf: 1.
	(self textOf: 1)
		add: 'abc';
		removeAt: 1.
	self deny: people first isSettled.
	self
		assert: (self
				 labelsIn: people first
				 client: 1
				 from: clock
				 length: 1)
		equals: #( nil ).
	people first settle.
	self assert: people first isSettled.
	self
		assert: (self
				 labelsIn: people first
				 client: 1
				 from: clock
				 length: 1)
		equals: #( 'user a' )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testDeletionIsRecordedOnce [
	"Neither a second client nor a mapping that failed makes a second record."

	| reader |
	people first stop.
	(documents first getMap: 'users') at: 'broken' put: 1.
	reader := YPermanentUserData on: documents first.
	2 timesRepeat: [ self should: [ reader mapTo: 'broken' ] raise: YError ].
	reader
		mapTo: 'user a';
		map: 8 to: 'user a'.
	(self textOf: 1) add: 'abc'.
	(self textOf: 1) removeAt: 1.
	self assert: ((self recordOf: 'user a' in: documents first) at: 'ds') size equals: 1.
	self assert: (reader clientsOf: 'user a') equals: #( 1 8 )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testExampleOfYjs [
	"The three documents of `testPermanentUserData` in the tests of Yjs, with an answer for every element."

	| clocks late reader before |
	clocks := #( 1 2 ) collect: [ :each | self clockOf: each ].
	(self textOf: 1)
		insert: 'xhi' at: 1;
		removeAt: 1.
	(self textOf: 2)
		insert: 'hxxi' at: 1;
		removeFrom: 2 to: 3.
	self exchange.
	late := self lateDocument.
	reader := YPermanentUserData on: late.
	self assert: (self textOf: 1) string equals: (self textOf: 2) string.
	people , { reader } do: [ :each |
			self assert: (each labelOfClient: 1) equals: 'user a'.
			self assert: (each labelOfClient: 2) equals: 'user b'.
			self
				assert: (self
						 labelsIn: each
						 client: 1
						 from: clocks first
						 length: 3)
				equals: #( 'user a' nil nil ).
			self
				assert: (self
						 labelsIn: each
						 client: 2
						 from: clocks last
						 length: 4)
				equals: #( nil 'user b' 'user b' nil ) ].
	before := late asUpdate.
	self assert: before equals: documents first asUpdate.
	reader mapTo: 'user a'.
	self assert: (reader clientsOf: 'user a') equals: #( 1 3 )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testFilter [

	| clock |
	people first mapTo: 'user a' filter: [ :transaction | transaction origin ~= 'cleaning' ].
	clock := self clockOf: 1.
	(self textOf: 1) add: 'abc'.
	documents first transact: [ (self textOf: 1) removeAt: 1 ] origin: 'cleaning'.
	documents first transact: [ (self textOf: 1) removeAt: 1 ] origin: 'typing'.
	self
		assert: (self
				 labelsIn: people first
				 client: 1
				 from: clock
				 length: 3)
		equals: #( nil 'user a' nil )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testFilterGetsTheDeletions [

	| sets |
	sets := OrderedCollection new.
	people first mapTo: 'user a' filter: [ :transaction :set |
			sets add: set.
			false ].
	(self textOf: 1) add: 'abc'.
	(self textOf: 1) removeAt: 1.
	self assert: sets size equals: 1.
	self assert: sets first clients asArray equals: #( 1 ).
	self assertEmpty: ((self recordOf: 'user a' in: documents first) at: 'ds')
]

{ #category : 'tests' }
YPermanentUserDataTest >> testLabelTakenAway [
	"It stays away, although the copy goes on deleting."

	(self textOf: 1) add: 'abc'.
	self exchange.
	(documents last getMap: 'users') removeKey: 'user a'.
	self exchange.
	(self textOf: 1) removeAt: 1.
	self assert: people first labels equals: #( 'user b' ).
	self assert: (people first labelOfClient: 1) equals: nil.
	self assert: (documents first getMap: 'users') keys equals: #( 'user b' )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testLabelThatComesBack [
	"What was deleted in between is recorded then."

	| clock |
	clock := self clockOf: 1.
	(self textOf: 1) add: 'abc'.
	(documents first getMap: 'users') removeKey: 'user a'.
	(self textOf: 1) removeAt: 1.
	self assertEmpty: people first labels.
	people first mapTo: 'user a'.
	self assert: (people first labelOfDeleted: (YId client: 1 clock: clock)) equals: 'user a'.
	self assert: ((self recordOf: 'user a' in: documents first) at: 'ds') size equals: 1
]

{ #category : 'tests' }
YPermanentUserDataTest >> testNewClientNumber [
	"A copy of the image that was saved gets a number of its own, and keeps the label."

	documents first clientId: 11.
	(self textOf: 1) add: 'abc'.
	self assert: (people first labelOfClient: 11) equals: 'user a'.
	self assert: (people first clientsOf: 'user a') equals: #( 1 11 )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testOldData [
	"The bytes come from Yjs 13.6.33: client 1 is 'user a', wrote 'abc' and removed the 'b'. The Pharo document writes the same."

	| bytes reader |
	bytes := #[ 1 8 1 0 39 1 5 117 115 101 114 115 6 117 115 101 114 32 97 1 39 0 1 0 3 105 100 115 0 39 0 1 0 2 100 115 0 8 0 1 1 1
	            125 1 4 1 4 116 101 120 116 1 97 129 1 4 1 132 1 5 1 99 3 0 1 2 5 1 1 1 5 1 1 1 1 5 1 ].
	reader := YPermanentUserData on: (YDocument fromUpdate: bytes).
	self assert: (reader labelOfClient: 1) equals: 'user a'.
	self
		assert: (self
				 labelsIn: reader
				 client: 1
				 from: 4
				 length: 3)
		equals: #( nil 'user a' nil ).
	(self textOf: 1) add: 'abc'.
	(self textOf: 1) removeAt: 2.
	self assert: documents first asUpdate equals: bytes
]

{ #category : 'tests' }
YPermanentUserDataTest >> testOneLabelOnTwoClients [
	"The second client uses the label after it received it. Then nothing is lost."

	| clock |
	clock := self clockOf: 1.
	(self textOf: 1) add: 'abc'.
	self exchange.
	people last stop.
	people at: 2 put: (YPermanentUserData on: documents last).
	people last mapTo: 'user a'.
	(self textOf: 1) removeAt: 1.
	(self textOf: 2) removeAt: 3.
	self exchange.
	people do: [ :each |
			self assertCollection: (each clientsOf: 'user a') hasSameElements: #( 1 2 ).
			self
				assert: (self
						 labelsIn: each
						 client: 1
						 from: clock
						 length: 3)
				equals: #( 'user a' nil 'user a' ) ]
]

{ #category : 'tests' }
YPermanentUserDataTest >> testOneLabelWrittenAtTheSameTime [
	"One of the two records wins. The clients are written into it again, and the deletions of the other are lost, as in Yjs."

	| clocks reader |
	self connectWithLabels: #( 'user a' 'user a' ).
	clocks := #( 1 2 ) collect: [ :each | self clockOf: each ].
	#( 1 2 ) do: [ :each |
			(self textOf: each)
				add: 'text';
				removeAt: 1 ].
	self
		assert: (self
				 labelsIn: people first
				 client: 1
				 from: clocks first
				 length: 1)
		equals: #( 'user a' ).
	self exchange.
	self exchange.
	reader := YPermanentUserData on: self lateDocument.
	people , { reader } do: [ :each |
			self assertCollection: (each clientsOf: 'user a') hasSameElements: #( 1 2 ).
			self
				assert: (self
						 labelsIn: each
						 client: 1
						 from: clocks first
						 length: 1)
				equals: #( nil ).
			self
				assert: (self
						 labelsIn: each
						 client: 2
						 from: clocks last
						 length: 1)
				equals: #( 'user a' ) ].
	(self textOf: 1) removeAt: 1.
	self exchange.
	self assert: (people last deletionsOf: 'user a') equals: (people first deletionsOf: 'user a').
	self deny: (people first deletionsOf: 'user a') equals: (reader deletionsOf: 'user a')
]

{ #category : 'tests' }
YPermanentUserDataTest >> testOtherPlace [

	| document map reader |
	document := documents first.
	map := document getMap: 'authors'.
	reader := YPermanentUserData on: document users: map.
	reader map: 9 to: 'user c'.
	self assert: reader labels equals: #( 'user c' ).
	self assert: map keys equals: #( 'user c' ).
	self assert: people first labels equals: #( 'user a' )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testPartsOfADeletion [

	| clock parts |
	clock := self clockOf: 1.
	(self textOf: 1) add: 'abcdef'.
	self exchange.
	(self textOf: 1) removeFrom: 1 to: 3.
	(self textOf: 2) removeFrom: 3 to: 5.
	self exchange.
	parts := OrderedCollection new.
	people first labelsOfDeleted: (YId client: 1 clock: clock) length: 6 do: [ :start :length :labels |
			parts add: {
					(start - clock).
					length.
					labels } ].
	self
		assert: parts asArray
		equals: #( #( 0 2 #( 'user a' ) ) #( 2 1 #( 'user a' 'user b' ) ) #( 3 2 #( 'user b' ) ) #( 5 1 #(  ) ) )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testReaderWritesNothing [

	| document reader updates |
	updates := OrderedCollection new.
	self exchange.
	document := self lateDocument.
	document whenUpdatedDo: [ :event | updates add: event ] for: self.
	reader := YPermanentUserData on: document.
	self assert: (reader labelOfClient: 2) equals: 'user b'.
	self assertEmpty: updates.
	(document getText: 'text')
		add: 'abc';
		removeAt: 1.
	self assert: updates size equals: 2.
	self assert: (reader clientsOf: 'user a') equals: #( 1 )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testReceivedDeletionIsNotRecorded [

	| clock |
	clock := self clockOf: 1.
	(self textOf: 1) add: 'abc'.
	self exchange.
	(self textOf: 1) removeAt: 2.
	self exchange.
	self
		assert: (self
				 labelsIn: people last
				 client: 1
				 from: clock
				 length: 3)
		equals: #( nil 'user a' nil ).
	self assertEmpty: ((self recordOf: 'user b' in: documents last) at: 'ds')
]

{ #category : 'tests' }
YPermanentUserDataTest >> testRecordThatIsGoneForAWhile [
	"The update that takes a record away can come before the one with the record that replaces it. Yjs fails then."

	| clock updates |
	self connectWithLabels: #( 'user a' 'user a' ).
	updates := OrderedCollection new.
	documents last whenUpdatedDo: [ :event | updates add: event update ].
	clock := self clockOf: 1.
	(self textOf: 1) add: 'abc'.
	self sendFrom: 1 to: 2.
	documents first applyUpdate: updates first.
	self assertEmpty: people first labels.
	self assert: (people first labelOfClient: 1) equals: nil.
	(self textOf: 1) removeAt: 1.
	self assert: people first isSettled.
	self sendFrom: 2 to: 1.
	self assert: people first labels equals: #( 'user a' ).
	self assert: (people first labelOfClient: 1) equals: 'user a'.
	self assert: (people first labelOfDeleted: (YId client: 1 clock: clock)) equals: 'user a'.
	self exchange.
	self assert: ((YPermanentUserData on: self lateDocument) labelOfDeleted: (YId client: 1 clock: clock)) equals: 'user a'
]

{ #category : 'tests' }
YPermanentUserDataTest >> testRecordThatIsReplacedWhileADeletionWaits [
	"The deletion goes into the new record. Yjs fails, and it has no label there."

	| clock |
	self connectWithLabels: #( 'user a' 'user a' ).
	people first deferWrites.
	clock := self clockOf: 1.
	(self textOf: 1)
		add: 'abc';
		removeAt: 1.
	self sendFrom: 2 to: 1.
	self assert: (people first labelOfDeleted: (YId client: 1 clock: clock)) equals: nil.
	people first settle.
	self assert: people first isSettled.
	self assert: (people first labelOfDeleted: (YId client: 1 clock: clock)) equals: 'user a'.
	self assertCollection: (people first clientsOf: 'user a') hasSameElements: #( 1 2 )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testStopInFilter [
	"Nothing is written after stop, also when the filter sends it and accepts the deletion."

	people first mapTo: 'user a' filter: [ :transaction |
			people first stop.
			true ].
	(self textOf: 1)
		add: 'abc';
		removeAt: 1.
	self assertEmpty: ((self recordOf: 'user a' in: documents first) at: 'ds')
]

{ #category : 'tests' }
YPermanentUserDataTest >> testStopInTheTransactionThatDeletes [

	| before |
	(self textOf: 1) add: 'abc'.
	(self textOf: 1) whenChangedDo: [ people first stop ] for: self.
	before := (self recordOf: 'user a' in: documents first) at: 'ds'.
	(self textOf: 1) removeAt: 1.
	self assert: ((self recordOf: 'user a' in: documents first) at: 'ds') equals: before.
	self assert: people first isSettled
]

{ #category : 'tests' }
YPermanentUserDataTest >> testStopWithPendingWrite [

	| before |
	people first deferWrites.
	(self textOf: 1)
		add: 'abc';
		removeAt: 1.
	before := documents first asUpdate.
	people first stop.
	self assert: people first isSettled.
	people first settle.
	self assert: documents first asUpdate equals: before.
	self assert: people first labels equals: #( 'user a' ).
	self should: [ people first mapTo: 'user a' ] raise: YError
]

{ #category : 'tests' }
YPermanentUserDataTest >> testTwoLabelsForOneClient [

	people first map: 7 to: 'user a'.
	people last map: 7 to: 'user b'.
	self exchange.
	self assert: (people collect: [ :each | each labelOfClient: 7 ]) equals: #( 'user b' 'user a' ).
	people do: [ :each | self assertCollection: (each labelsOfClient: 7) hasSameElements: #( 'user a' 'user b' ) ]
]

{ #category : 'tests' }
YPermanentUserDataTest >> testTwoLabelsForOneDeletion [
	"The two copies hold the same, and answer another label first. Only all labels together say what is known."

	| clock id |
	clock := self clockOf: 1.
	(self textOf: 1) add: 'abc'.
	self exchange.
	#( 1 2 ) do: [ :each | (self textOf: each) removeAt: 2 ].
	self exchange.
	id := YId client: 1 clock: clock + 1.
	self assert: (people collect: [ :each | each labelOfDeleted: id ]) equals: #( 'user a' 'user b' ).
	people do: [ :each | self assertCollection: (each labelsOfDeleted: id) hasSameElements: #( 'user a' 'user b' ) ]
]

{ #category : 'tests' }
YPermanentUserDataTest >> testUndo [
	"What comes back is new text of who undid the deletion. The old one stays deleted, with its label."

	| clock manager |
	clock := self clockOf: 1.
	(self textOf: 1) add: 'abc'.
	self exchange.
	manager := YUndoManager on: (self textOf: 2).
	(self textOf: 2) removeAt: 2.
	manager undo.
	self assert: (self textOf: 2) string equals: 'abc'.
	self
		assert: (self
				 labelsIn: people last
				 client: 1
				 from: clock
				 length: 3)
		equals: #( nil 'user b' nil ).
	manager redo.
	self assert: (self textOf: 2) string equals: 'ac'.
	self assert: (people last deletionsOf: 'user b') clients asArray equals: #( 1 2 )
]

{ #category : 'tests' }
YPermanentUserDataTest >> testUndoOfTheWholeDocument [
	"What I write is no step of somebody who undoes."

	| manager |
	(self textOf: 1) add: 'abc'.
	manager := YUndoManager on: documents first.
	(self textOf: 1) removeAt: 2.
	self assert: manager undoSteps size equals: 1.
	manager undo.
	self assert: ((self recordOf: 'user a' in: documents first) at: 'ds') size equals: 1
]

{ #category : 'accessing' }
YPermanentUserDataTest >> textOf: anInteger [

	^ (documents at: anInteger) getText: 'text'
]
