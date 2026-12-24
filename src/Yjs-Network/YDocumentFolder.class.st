"
I keep documents in a folder. A document that I open is written as it changes, and is the same when I open it again, also after the image ended in the middle of something.

```smalltalk
| directory folder |
directory := FileSystem memory / 'documents'.
folder := YDocumentFolder on: directory.
((folder open: 'notes') getText: 'text') add: 'Hello'.
folder close.
((YDocumentFolder on: directory) open: 'notes') in: [ :document | (document getText: 'text') string ]. ""'Hello'""
```

Each document has a file of its own, a YDocumentFile. An update that waits for another one is in it too. Only one image at a time may use a folder.
"
Class {
	#name : 'YDocumentFolder',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'entries'
	],
	#category : 'Yjs-Network-Storage',
	#package : 'Yjs-Network',
	#tag : 'Storage'
}

{ #category : 'instance creation' }
YDocumentFolder class >> on: aFileReference [
	"The folder is made when it is not there."

	^ self new
		  setDirectory: aFileReference asFileReference;
		  yourself
]

{ #category : 'opening' }
YDocumentFolder >> close [
	"No document is written any more."

	entries keys do: [ :each | self close: each ]
]

{ #category : 'opening' }
YDocumentFolder >> close: aString [
	"The document is not written any more."

	(entries removeKey: aString ifAbsent: [ ^ self ]) close
]

{ #category : 'accessing' }
YDocumentFolder >> directory [

	^ directory
]

{ #category : 'private' }
YDocumentFolder >> fileFor: aString [
	"Answer the file for a name. Letters and digits stand for themselves and all else is written in hexadecimal, large letters too, as on some disks a large letter is the same as a small one."

	| encoded |
	encoded := String streamContents: [ :stream |
			           aString utf8Encoded do: [ :byte |
					           | character |
					           character := Character value: byte.
					           ((character between: $a and: $z) or: [
						            (character between: $0 and: $9) or: [ character = $- or: [ character = $_ ] ] ])
						           ifTrue: [ stream nextPut: character ]
						           ifFalse: [
								           stream nextPut: $%.
								           byte printOn: stream base: 16 nDigits: 2 ] ] ].
	encoded size > 200 ifTrue: [ YStorageError signal: 'The name of the document is too long' ].
	^ directory / (encoded ifEmpty: [ '%' ]) , YDocumentFile extension
]

{ #category : 'accessing' }
YDocumentFolder >> fileOf: aString [
	"Answer the YDocumentFile of an open document, or nil."

	^ entries at: aString ifAbsent: [ nil ]
]

{ #category : 'accessing' }
YDocumentFolder >> includes: aString [
	"Answer whether there is a document with this name."

	^ (entries includesKey: aString) or: [ (self fileFor: aString) exists ]
]

{ #category : 'initialization' }
YDocumentFolder >> initialize [

	super initialize.
	entries := Dictionary new
]

{ #category : 'private' }
YDocumentFolder >> nameOf: aFileReference [

	| encoded bytes |
	encoded := aFileReference basenameWithoutExtension readStream.
	bytes := ByteArray streamContents: [ :stream |
			         [ encoded atEnd ] whileFalse: [
					         | character |
					         character := encoded next.
					         character = $%
						         ifTrue: [ encoded atEnd ifFalse: [ stream nextPut: (Integer readFrom: (encoded next: 2) radix: 16) ] ]
						         ifFalse: [ stream nextPut: character asInteger ] ] ].
	^ bytes utf8Decoded
]

{ #category : 'accessing' }
YDocumentFolder >> names [
	"Answer the names of all documents here, open or not."

	^ (directory files select: [ :each | each extension = YDocumentFile extension ] thenCollect: [ :each | self nameOf: each ]) sort
]

{ #category : 'opening' }
YDocumentFolder >> open: aString [
	"Answer the document with this name, a new one when there is none. While it is open it is always the same object."

	^ self open: aString into: [ YDocument new ]
]

{ #category : 'opening' }
YDocumentFolder >> open: aString into: aBlock [
	"aBlock answers the document that takes the changes in the file. A program that defines its types before it reads them, or that keeps what was deleted, gives one."

	^ (entries at: aString ifAbsentPut: [ YDocumentFile on: (self fileFor: aString) name: aString document: aBlock value ]) document
]

{ #category : 'printing' }
YDocumentFolder >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: directory;
		nextPut: $)
]

{ #category : 'opening' }
YDocumentFolder >> remove: aString [
	"Delete the document with this name."

	self close: aString.
	(self fileFor: aString) ensureDelete
]

{ #category : 'initialization' }
YDocumentFolder >> setDirectory: aFileReference [

	directory := aFileReference.
	directory ensureCreateDirectory
]
