"
I test that documents in a folder come back, also after the image ended at a bad moment.
"
Class {
	#name : 'YDocumentFolderTest',
	#superclass : 'TestCase',
	#instVars : [
		'directory',
		'folder'
	],
	#category : 'Yjs-Network-Tests',
	#package : 'Yjs-Network-Tests'
}

{ #category : 'running' }
YDocumentFolderTest >> bytesOf: aString [

	^ (self fileOf: aString) binaryReadStreamDo: [ :stream | stream upToEnd ]
]

{ #category : 'running' }
YDocumentFolderTest >> fileOf: aString [

	^ directory / (aString , '.yjs')
]

{ #category : 'running' }
YDocumentFolderTest >> openFolder [
	"As a new image does. The files of the one before are not closed."

	folder := YDocumentFolder on: directory
]

{ #category : 'running' }
YDocumentFolderTest >> setUp [

	super setUp.
	directory := FileSystem memory / 'documents'.
	self openFolder
]

{ #category : 'tests' }
YDocumentFolderTest >> testBlockGivesTheDocument [
	"A document that keeps what was deleted."

	| document |
	document := folder open: 'notes' into: [
			            YDocument new
				            isCollecting: false;
				            yourself ].
	self deny: document isCollecting
]

{ #category : 'tests' }
YDocumentFolderTest >> testClosedDocumentIsNotWritten [

	| document |
	document := folder open: 'notes'.
	folder close.
	(document getText: 'text') add: 'Hello'.
	self assertEmpty: (self textOf: 'notes')
]

{ #category : 'tests' }
YDocumentFolderTest >> testCutAtAnyPlace [
	"The image may stop while it writes. What was whole before is there, and nothing else."

	| text whole ends |
	text := (folder open: 'notes') getText: 'text'.
	ends := OrderedCollection new.
	'abc' do: [ :each |
			text add: each.
			ends add: (self bytesOf: 'notes') size ].
	whole := self bytesOf: 'notes'.
	0 to: whole size do: [ :size |
			self write: (whole first: size) to: 'notes'.
			self openFolder.
			self assert: (self textOf: 'notes') equals: ('abc' first: (ends count: [ :each | each <= size ])).
			(directory / 'notes.yjs.damaged') ensureDelete ]
]

{ #category : 'tests' }
YDocumentFolderTest >> testFailedWrite [
	"What could not be written is written with the next update."

	| text file |
	text := (folder open: 'notes') getText: 'text'.
	text add: 'a'.
	file := folder fileOf: 'notes'.
	(file instVarNamed: #stream) close.
	file instVarNamed: #stream put: (ReadStream on: #[  ]).
	self should: [ text add: 'b' ] raise: ShouldNotImplement.
	file instVarNamed: #stream put: nil.
	text add: 'c'.
	self openFolder.
	self assert: (self textOf: 'notes') equals: 'abc'
]

{ #category : 'tests' }
YDocumentFolderTest >> testFileStaysSmall [
	"A text that is typed and deleted again does not grow for ever."

	| text file |
	text := (folder open: 'notes') getText: 'text'.
	file := folder fileOf: 'notes'.
	file growth: 1000.
	300 timesRepeat: [
			text add: $a.
			text removeFrom: 1 to: 1 ].
	self assert: file size < 2500.
	self assert: file size equals: (self fileOf: 'notes') size
]

{ #category : 'tests' }
YDocumentFolderTest >> testForeignFile [

	self write: 'Something else' asByteArray to: 'notes'.
	self should: [ folder open: 'notes' ] raise: YStorageError.
	self assert: (self bytesOf: 'notes') equals: 'Something else' asByteArray
]

{ #category : 'tests' }
YDocumentFolderTest >> testImageThatStartsAgain [
	"The image was saved, then more was written, then it starts again as it was saved."

	| old new |
	old := folder open: 'notes'.
	(old getText: 'text') add: 'a'.
	new := (YDocumentFolder on: directory) open: 'notes'.
	(new getText: 'text') add: 'b'.
	(folder fileOf: 'notes') instVarNamed: #session put: nil.
	(old getText: 'text') add: 'c'.
	self assert: (old getText: 'text') size equals: 3.
	self openFolder.
	self assert: (self textOf: 'notes') asSet size equals: 3
]

{ #category : 'tests' }
YDocumentFolderTest >> testNameTooLong [

	self should: [ folder open: (String new: 201 withAll: $a) ] raise: YStorageError
]

{ #category : 'tests' }
YDocumentFolderTest >> testNames [
	"Each name has a file of its own on every disk, and none leaves the folder."

	| names |
	names := #( '' '../notes' 'Notes' 'a b' 'a/b' 'notes' '%41' ) , { 'Zoé' }.
	names do: [ :each | ((folder open: each) getText: 'text') add: each , '!' ].
	folder close.
	self assert: directory files size equals: names size.
	self assert: (directory files collect: [ :each | each basename asLowercase ] as: Set) size equals: names size.
	self openFolder.
	self assertCollection: folder names hasSameElements: names.
	names do: [ :each | self assert: (self textOf: each) equals: each , '!' ]
]

{ #category : 'tests' }
YDocumentFolderTest >> testOpenAgain [

	((folder open: 'notes') getText: 'text') add: 'Hello'.
	folder close.
	self openFolder.
	self assert: (self textOf: 'notes') equals: 'Hello'.
	self assert: folder names equals: #( 'notes' )
]

{ #category : 'tests' }
YDocumentFolderTest >> testOpenAgainWithoutClose [
	"Each update is on the disk as soon as it is made."

	| text |
	text := (folder open: 'notes') getText: 'text'.
	'Hello' do: [ :each | text add: each ].
	self openFolder.
	self assert: (self textOf: 'notes') equals: 'Hello'.
	self deny: (folder fileOf: 'notes') isDamaged
]

{ #category : 'tests' }
YDocumentFolderTest >> testRemove [

	((folder open: 'notes') getText: 'text') add: 'Hello'.
	self assert: (folder includes: 'notes').
	folder remove: 'notes'.
	self deny: (folder includes: 'notes').
	self assertEmpty: folder names
]

{ #category : 'tests' }
YDocumentFolderTest >> testSameDocumentWhileOpen [

	| document |
	document := folder open: 'notes'.
	self assert: (folder open: 'notes') identicalTo: document.
	folder close: 'notes'.
	self deny: (folder open: 'notes') identicalTo: document
]

{ #category : 'tests' }
YDocumentFolderTest >> testSpoiledUpdate [
	"What comes after it is there. What needs it waits."

	| document whole |
	document := folder open: 'notes'.
	(document getMap: 'map') at: 'a' put: 1.
	folder close.
	document := folder open: 'notes'.
	(document getMap: 'map') at: 'b' put: 2.
	whole := self bytesOf: 'notes'.
	whole at: whole size put: (whole last bitXor: 1).
	self write: whole to: 'notes'.
	self openFolder.
	document := folder open: 'notes'.
	self assert: (folder fileOf: 'notes') isDamaged.
	self assert: (document getMap: 'map') keys asArray equals: #( 'a' ).
	self assert: (directory / 'notes.yjs.damaged' binaryReadStreamDo: [ :stream | stream upToEnd ]) equals: whole.
	self openFolder.
	folder open: 'notes'.
	self deny: (folder fileOf: 'notes') isDamaged
]

{ #category : 'tests' }
YDocumentFolderTest >> testStopBetweenTheStepsOfARewrite [

	| whole |
	((folder open: 'notes') getText: 'text') add: 'Hello'.
	folder close.
	whole := self bytesOf: 'notes'.
	directory / 'notes.yjs.next' binaryWriteStreamDo: [ :stream | stream nextPutAll: (whole first: 20) ].
	self openFolder.
	self assert: (self textOf: 'notes') equals: 'Hello'.
	folder close.
	directory / 'notes.yjs' renameTo: 'notes.yjs.next'.
	self openFolder.
	self assert: (self textOf: 'notes') equals: 'Hello'
]

{ #category : 'tests' }
YDocumentFolderTest >> testUpdateBeforeTheOneItNeeds [
	"The document cannot use it yet and announces nothing. It is in the file all the same, whether the folder was closed or the image just stopped."

	| updates source text |
	updates := OrderedCollection new.
	source := YDocument new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	text := source getText: 'text'.
	text
		add: 'a';
		add: 'b';
		removeAt: 1.
	{
		[ folder close ].
		[ ] } do: [ :end |
			updates allButFirst do: [ :each | (folder open: 'notes') applyUpdate: each ].
			end value.
			self openFolder.
			self assert: (folder open: 'notes') isWaiting.
			self assertEmpty: (self textOf: 'notes').
			(folder open: 'notes') applyUpdate: updates first.
			self deny: (folder open: 'notes') isWaiting.
			self assert: (self textOf: 'notes') equals: 'b'.
			folder remove: 'notes' ]
]

{ #category : 'tests' }
YDocumentFolderTest >> testWaitingUpdateIsWrittenOnce [

	| updates source document size |
	updates := OrderedCollection new.
	source := YDocument new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	(source getArray: 'list')
		add: 1;
		add: 2.
	document := folder open: 'notes'.
	document applyUpdate: updates second.
	size := (folder fileOf: 'notes') size.
	document
		transact: [ ];
		applyUpdate: #[ 0 0 ].
	self assert: (folder fileOf: 'notes') size equals: size
]

{ #category : 'running' }
YDocumentFolderTest >> textOf: aString [

	^ ((folder open: aString) getText: 'text') string
]

{ #category : 'running' }
YDocumentFolderTest >> write: aByteArray to: aString [

	(self fileOf: aString)
		ensureDelete;
		binaryWriteStreamDo: [ :stream | stream nextPutAll: aByteArray ]
]
