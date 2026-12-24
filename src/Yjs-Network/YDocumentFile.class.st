"
I am the file of one document in a YDocumentFolder. Each update is added at my end, with its size and a checksum in front. When I have grown by much I am written anew, with one update that holds everything.

An update may come before another one that it needs. The document keeps it without announcing a change, and I write it too. `waitingStructs` and `waitingDeletions` are what the document kept when I looked last.

What cannot be read is left out: the last update, when the image or the computer stopped while it was written, or one that the disk spoiled. Then `isDamaged` is true, and the file as it was is kept beside me, under a name that ends in `.damaged`.

- `growth` is the number of bytes after which I am written anew, at least as many as the document had then.
"
Class {
	#name : 'YDocumentFile',
	#superclass : 'Object',
	#instVars : [
		'file',
		'name',
		'document',
		'stream',
		'size',
		'baseSize',
		'isDamaged',
		'growth',
		'isBehind',
		'session',
		'waitingStructs',
		'waitingDeletions'
	],
	#category : 'Yjs-Network-Storage',
	#package : 'Yjs-Network',
	#tag : 'Storage'
}

{ #category : 'constants' }
YDocumentFile class >> extension [

	^ 'yjs'
]

{ #category : 'constants' }
YDocumentFile class >> header [
	"Every file begins with this, and the version of its form."

	^ #[ 89 74 83 76 79 71 48 49 ] "YJSLOG01"
]

{ #category : 'instance creation' }
YDocumentFile class >> on: aFileReference name: aString document: aDocument [
	"Bring what is in the file into aDocument, and write the changes that follow."

	^ self new
		  setFile: aFileReference name: aString document: aDocument;
		  open;
		  yourself
]

{ #category : 'writing' }
YDocumentFile >> append: aByteArray [
	"When this fails, what I miss is written with the next update."

	self checkSession.
	(isBehind or: [ size - baseSize > (growth max: baseSize) ]) ifTrue: [ ^ self rewrite ].
	isBehind := true.
	self write: aByteArray on: stream.
	stream flush.
	isBehind := false.
	size := size + aByteArray size + 8
]

{ #category : 'writing' }
YDocumentFile >> appendWaiting [
	"Write what the document keeps for later, when that changed."

	| store |
	store := document store.
	(store pendingStructs == waitingStructs and: [ store pendingDeletions = waitingDeletions ]) ifTrue: [ ^ self ].
	document waitingUpdate ifNotNil: [ :update | self append: update ].
	self noteWaiting
]

{ #category : 'reading' }
YDocumentFile >> apply: aByteArray [

	[ document applyUpdate: aByteArray origin: self ]
		on: YError
		do: [ isDamaged := true ]
]

{ #category : 'opening' }
YDocumentFile >> checkSession [
	"An image that was saved with me in it starts again with the document of that time. Changes may have been written since: they are read again."

	session == Smalltalk session ifFalse: [ self load ]
]

{ #category : 'opening' }
YDocumentFile >> close [
	"End with one update that holds everything, and let go of the document."

	document stopTelling: self.
	stream ifNil: [ ^ self ].
	document critical: [
			self checkSession.
			(isBehind or: [ size > baseSize ]) ifTrue: [ self rewrite ] ].
	stream close.
	stream := nil
]

{ #category : 'accessing' }
YDocumentFile >> document [

	^ document
]

{ #category : 'writing' }
YDocumentFile >> finishRewrite [
	"The image may have stopped between the two steps that replace me. The new file is whole when the old one is gone."

	| next |
	next := self nextFile.
	next exists ifFalse: [ ^ self ].
	file exists
		ifTrue: [ next delete ]
		ifFalse: [ next renameTo: file basename ]
]

{ #category : 'accessing' }
YDocumentFile >> growth [

	^ growth
]

{ #category : 'accessing' }
YDocumentFile >> growth: anInteger [

	growth := anInteger
]

{ #category : 'initialization' }
YDocumentFile >> initialize [

	super initialize.
	growth := 1024 * 1024.
	size := baseSize := 0.
	isDamaged := isBehind := false
]

{ #category : 'accessing' }
YDocumentFile >> isDamaged [
	"Answer whether something could not be read when I was opened."

	^ isDamaged
]

{ #category : 'reading' }
YDocumentFile >> keepDamaged [

	| copy |
	copy := file parent / (file basename , '.damaged').
	copy exists ifFalse: [ file copyTo: copy ]
]

{ #category : 'opening' }
YDocumentFile >> load [

	self finishRewrite.
	file exists
		ifTrue: [ self read ]
		ifFalse: [ self rewrite ]
]

{ #category : 'accessing' }
YDocumentFile >> name [

	^ name
]

{ #category : 'writing' }
YDocumentFile >> nextFile [

	^ file parent / (file basename , '.next')
]

{ #category : 'writing' }
YDocumentFile >> noteWaiting [

	waitingStructs := document store pendingStructs.
	waitingDeletions := document store pendingDeletions
]

{ #category : 'opening' }
YDocumentFile >> open [

	self
		load;
		noteWaiting.
	document
		whenUpdatedDo: [ :event | self append: event update ] for: self;
		when: YTransactionCleaned do: [ :event | self appendWaiting ] for: self
]

{ #category : 'writing' }
YDocumentFile >> openStream [

	stream := file binaryWriteStream.
	stream setToEnd
]

{ #category : 'reading' }
YDocumentFile >> read [
	"Apply all the updates. Many small ones become one."

	| updates isNew |
	isNew := document stateVector isEmpty and: [ document isWaiting not ].
	session := Smalltalk session.
	updates := self updatesIn: (file binaryReadStreamDo: [ :input | input upToEnd ]).
	document transact: [ updates do: [ :each | self apply: each ] ] origin: self.
	isDamaged ifTrue: [ self keepDamaged ].
	(isNew and: [ isDamaged not and: [ updates size = 1 ] ])
		ifTrue: [
				size := baseSize := file size.
				self openStream ]
		ifFalse: [ self rewrite ]
]

{ #category : 'writing' }
YDocumentFile >> rewrite [
	"Write one update that holds everything into a new file, which then takes the place of the old one."

	| next |
	isBehind := true.
	session := Smalltalk session.
	next := self nextFile.
	next ensureDelete.
	next binaryWriteStreamDo: [ :output |
			output nextPutAll: self class header.
			self write: document asUpdate on: output ].
	stream ifNotNil: [ stream close ].
	file ensureDelete.
	next renameTo: file basename.
	size := baseSize := file size.
	self openStream.
	isBehind := false
]

{ #category : 'initialization' }
YDocumentFile >> setFile: aFileReference name: aString document: aDocument [

	file := aFileReference.
	name := aString.
	document := aDocument
]

{ #category : 'accessing' }
YDocumentFile >> size [
	"Answer how many bytes I have on the disk."

	^ size
]

{ #category : 'reading' }
YDocumentFile >> updatesIn: aByteArray [
	"Answer the updates whose checksum is right."

	| input updates |
	(aByteArray beginsWith: self class header) ifFalse: [
			aByteArray size < self class header size ifTrue: [
					isDamaged := true.
					^ #(  ) ].
			YStorageError signal: file basename , ' is no document of this library' ].
	input := aByteArray readStream.
	input skip: self class header size.
	updates := OrderedCollection new.
	[ input atEnd ] whileFalse: [
			| length checksum bytes |
			length := (input next: 4) asInteger.
			checksum := (input next: 4) asInteger.
			bytes := input next: (length min: aByteArray size).
			(bytes size = length and: [ (CRC crc32FromCollection: bytes) = checksum ])
				ifTrue: [ updates add: bytes ]
				ifFalse: [ isDamaged := true ] ].
	^ updates
]

{ #category : 'writing' }
YDocumentFile >> write: aByteArray on: aStream [

	aStream
		nextPutAll: (aByteArray size asByteArrayOfSize: 4);
		nextPutAll: ((CRC crc32FromCollection: aByteArray) asByteArrayOfSize: 4);
		nextPutAll: aByteArray
]
