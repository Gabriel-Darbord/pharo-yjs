"
I am one end of a connection over which two copies of a document stay the same. I understand the messages of y-protocols and answer them, whatever carries them. My subclasses say how a message leaves in `send:`.

Each end begins with sendStateVector. The other one answers with what is missing, and from then on each update goes out as it happens. As the messages carry what a copy does not have, a connection may break at any time, and begin again.

YPeer on: aDocument sending: aBlock is one for a program that has a way of its own to send bytes:

```smalltalk
| here there left right |
here := YDocument new.
there := YDocument new.
(here getText: 'text') add: 'Hello'.
left := YPeer on: here sending: [ :bytes | right receive: bytes ].
right := YPeer on: there sending: [ :bytes | left receive: bytes ].
right sendStateVector.
(there getText: 'text') string. ""'Hello'""
```

Reference: `sync.js` and `auth.js` of y-protocols 1.0.7 and `y-websocket.js` of y-websocket 3.1.0 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YPeer',
	#superclass : 'Object',
	#instVars : [
		'document',
		'awareness',
		'isSynced'
	],
	#category : 'Yjs-Network-Protocol',
	#package : 'Yjs-Network',
	#tag : 'Protocol'
}

{ #category : 'constants' }
YPeer class >> awareness [

	^ 1
]

{ #category : 'constants' }
YPeer class >> awarenessQuery [

	^ 3
]

{ #category : 'messages' }
YPeer class >> message: anInteger with: aBlock [
	"Answer the bytes of a message of this kind. aBlock writes the rest of it."

	^ YWriter streamContents: [ :writer |
			  writer writeUint: anInteger.
			  aBlock value: writer ]
]

{ #category : 'messages' }
YPeer class >> messageWithStates: aByteArray [
	"Answer the message that tells who is here. The same bytes may go to many."

	^ self message: self awareness with: [ :writer | writer writeBytes: aByteArray ]
]

{ #category : 'messages' }
YPeer class >> messageWithUpdate: aByteArray [
	"Answer the message that tells a change. The same bytes may go to many."

	^ self message: self sync with: [ :writer |
			  writer
				  writeUint: 2;
				  writeBytes: aByteArray ]
]

{ #category : 'instance creation' }
YPeer class >> on: aDocument [

	^ self on: aDocument awareness: nil
]

{ #category : 'instance creation' }
YPeer class >> on: aDocument awareness: anAwareness [
	"anAwareness is nil where nobody asks who is here."

	^ self new
		  setDocument: aDocument awareness: anAwareness;
		  yourself
]

{ #category : 'instance creation' }
YPeer class >> on: aDocument awareness: anAwareness sending: aBlock [

	^ (YBlockPeer on: aDocument awareness: anAwareness)
		  sendBlock: aBlock;
		  yourself
]

{ #category : 'instance creation' }
YPeer class >> on: aDocument sending: aBlock [
	"aBlock gets the bytes of each message to send."

	^ self on: aDocument awareness: nil sending: aBlock
]

{ #category : 'constants' }
YPeer class >> permission [

	^ 2
]

{ #category : 'constants' }
YPeer class >> sync [

	^ 0
]

{ #category : 'sending' }
YPeer >> askForStates [
	"Ask the other end who is here."

	self send: self class awarenessQuery with: [ :writer |  ]
]

{ #category : 'accessing' }
YPeer >> awareness [
	"Answer the YAwareness that goes with the document, or nil."

	^ awareness
]

{ #category : 'receiving' }
YPeer >> beSynced [
	"The other end sent what I did not have."

	isSynced := true
]

{ #category : 'accessing' }
YPeer >> document [

	^ document
]

{ #category : 'initialization' }
YPeer >> initialize [

	super initialize.
	isSynced := false
]

{ #category : 'accessing' }
YPeer >> isSynced [
	"Answer whether the other end sent what I did not have."

	^ isSynced
]

{ #category : 'receiving' }
YPeer >> permissionDenied: aString [
	"The other end says that I may not have the document. My subclasses may tell it."

	
]

{ #category : 'receiving' }
YPeer >> receive: aByteArray [
	"Understand one message from the other end and answer it. Bytes that are no message are a YError. A kind of message that I do not know is left alone, as Yjs does."

	| reader kind |
	reader := YReader on: aByteArray.
	kind := reader readUint.
	kind = self class sync ifTrue: [ ^ self receiveSync: reader ].
	kind = self class awareness ifTrue: [ ^ self receiveStates: reader readBytes ].
	kind = self class permission ifTrue: [ ^ self receivePermission: reader ].
	kind = self class awarenessQuery ifTrue: [ self sendStates ]
]

{ #category : 'receiving' }
YPeer >> receivePermission: aReader [

	aReader readUint = 0 ifTrue: [ self permissionDenied: aReader readString ]
]

{ #category : 'receiving' }
YPeer >> receiveStates: aByteArray [

	awareness ifNotNil: [ awareness applyUpdate: aByteArray origin: self ]
]

{ #category : 'receiving' }
YPeer >> receiveSync: aReader [

	| kind |
	kind := aReader readUint.
	kind = 0 ifTrue: [ ^ self sendUpdateSince: aReader readBytes ].
	kind = 1 ifTrue: [
			self receiveUpdate: aReader readBytes.
			^ self beSynced ].
	kind = 2 ifTrue: [ ^ self receiveUpdate: aReader readBytes ].
	YDecodeError signal: 'Unknown kind of message: ' , kind printString
]

{ #category : 'receiving' }
YPeer >> receiveUpdate: aByteArray [
	"I am the origin of the change, so that nobody sends it back to where it came from."

	document applyUpdate: aByteArray origin: self
]

{ #category : 'sending' }
YPeer >> send: aByteArray [
	"Bring one message to the other end."

	self subclassResponsibility
]

{ #category : 'sending' }
YPeer >> send: anInteger with: aBlock [
	"Send a message of this kind. aBlock writes the rest of it."

	self send: (self class message: anInteger with: aBlock)
]

{ #category : 'sending' }
YPeer >> sendDenial: aString [
	"Say that the other end may not have the document, and why."

	self send: self class permission with: [ :writer |
			writer
				writeUint: 0;
				writeString: aString ]
]

{ #category : 'sending' }
YPeer >> sendStateVector [
	"Say what my document has. The other end answers with the rest."

	self send: self class sync with: [ :writer |
			writer
				writeUint: 0;
				writeBytes: document stateVectorBytes ]
]

{ #category : 'sending' }
YPeer >> sendStates [
	"Send who is here, when there is somebody."

	awareness ifNil: [ ^ self ].
	awareness clients ifNotEmpty: [ :clients | self sendStatesOf: clients ]
]

{ #category : 'sending' }
YPeer >> sendStatesOf: aCollection [
	"Send who these clients are. Those who are gone are told as gone."

	awareness ifNil: [ ^ self ].
	self send: (self class messageWithStates: (awareness updateFor: aCollection))
]

{ #category : 'sending' }
YPeer >> sendUpdate: aByteArray [

	self send: (self class messageWithUpdate: aByteArray)
]

{ #category : 'sending' }
YPeer >> sendUpdateSince: aByteArray [
	"Answer a state vector with what the other end does not have."

	self send: self class sync with: [ :writer |
			writer
				writeUint: 1;
				writeBytes: (document asUpdateSince: aByteArray) ]
]

{ #category : 'initialization' }
YPeer >> setDocument: aDocument awareness: anAwareness [

	document := aDocument.
	awareness := anAwareness
]
