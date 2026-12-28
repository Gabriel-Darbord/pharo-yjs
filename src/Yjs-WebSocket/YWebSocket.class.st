"
I am a WebSocket of Zinc for bytes, between programs that do not trust each other.

- A message has a maximum size, and is refused before it is read.
- Whoever sends does not wait for a slow network. What it does not take at once waits, see YFrameWriter, and when too much waits the connection ends.
- When nothing comes for `timeout` seconds I ask the other end whether it is still there, and when it says nothing either, the connection ends.
- `closeCode` and `closeReason` tell why the connection ended. 1006 says that it ended without a word.
"
Class {
	#name : 'YWebSocket',
	#superclass : 'ZnWebSocket',
	#instVars : [
		'maximumMessageSize',
		'maximumWaitingSize',
		'isEnding',
		'isAlive',
		'closeCode',
		'closeReason',
		'writer',
		'askedAt'
	],
	#category : 'Yjs-WebSocket-Sockets',
	#package : 'Yjs-WebSocket',
	#tag : 'Sockets'
}

{ #category : 'constants' }
YWebSocket class >> defaultMaximumMessageSize [

	^ 16 * 1024 * 1024
]

{ #category : 'private' }
YWebSocket >> askWhetherAlive [
	"Nothing came for a while. Answer false when I asked before already."

	isAlive ifFalse: [ ^ false ].
	askedAt := Time millisecondClockValue.
	isAlive := false.
	self ping.
	^ true
]

{ #category : 'running' }
YWebSocket >> break [
	"End the connection at once, without a word. The processes that wait for the socket go on, and find that it is closed."

	isEnding := true.
	stream socket ifNotNil: [ :socket | socket destroy ]
]

{ #category : 'running' }
YWebSocket >> breakLater [
	"The other end answers that it is over, but maybe there is no other end any more."

	[
		3 seconds wait.
		self break ] forkAt: Processor userSchedulingPriority named: 'WebSocket end'
]

{ #category : 'initialize-release' }
YWebSocket >> close [

	self closeWith: 1000 reason: ''
]

{ #category : 'accessing' }
YWebSocket >> closeCode [
	"Answer the number with which the connection ended."

	^ closeCode
]

{ #category : 'accessing' }
YWebSocket >> closeReason [

	^ closeReason
]

{ #category : 'running' }
YWebSocket >> closeWith: anInteger reason: aString [
	"Say why the connection ends, and end it."

	isEnding ifTrue: [ ^ self ].
	isEnding := true.
	closeCode := anInteger.
	closeReason := aString.
	self sendFrame: (ZnWebSocketFrame close
			 body: (ByteArray streamContents: [ :bytes |
							  bytes
								  nextPutAll: (anInteger asByteArrayOfSize: 2);
								  nextPutAll: (self shortened: aString utf8Encoded) ]);
			 yourself).
	self breakLater
]

{ #category : 'private' }
YWebSocket >> finish [
	"Let the last frames go out. When I am the one who ends, the other end has a moment to read them: closing at once would take them away. When they do not go out in time, nobody reads them."

	[
		(stream isConnected and: [ writer waitUntilEmptyFor: 2000 ]) ifFalse: [ ^ self break ].
		isAlive ifTrue: [ [ [ (stream next: 1024) size = 1024 ] whileTrue ] valueWithin: 2 seconds onTimeout: [ ] ].
		stream close ]
		on: NetworkError , PrimitiveFailed
		do: [ :error | self break ]
]

{ #category : 'private' }
YWebSocket >> handleControlFrame: aFrame [

	aFrame isPing ifTrue: [ ^ self pong: aFrame body ].
	aFrame isClose ifFalse: [ ^ self ].
	isEnding ifTrue: [
			isAlive := false.
			^ self ].
	isEnding := true.
	isAlive := false.
	aFrame size >= 2 ifTrue: [
			closeCode := aFrame body first * 256 + aFrame body second.
			closeReason := [ (aFrame body allButFirst: 2) utf8Decoded ]
				               on: Error
				               do: [ '' ] ].
	self sendFrame: ZnWebSocketFrame close
]

{ #category : 'reading' }
YWebSocket >> hasNothingToRead [
	"Look for data first: this also finds out that the other end is gone."

	^ [ isEnding not and: [ stream isDataAvailable not and: [ stream isConnected ] ] ]
		  on: NetworkError , PrimitiveFailed
		  do: [ :error | false ]
]

{ #category : 'initialization' }
YWebSocket >> initialize [

	super initialize.
	maximumMessageSize := self class defaultMaximumMessageSize.
	isEnding := false.
	isAlive := true.
	closeCode := 1006.
	closeReason := ''
]

{ #category : 'accessing' }
YWebSocket >> isEnding [
	"Answer whether the connection is over, or about to be."

	^ isEnding
]

{ #category : 'accessing' }
YWebSocket >> maximumMessageSize [
	"Answer how many bytes a message that I read may have."

	^ maximumMessageSize
]

{ #category : 'accessing' }
YWebSocket >> maximumMessageSize: anInteger [

	maximumMessageSize := anInteger
]

{ #category : 'accessing' }
YWebSocket >> maximumWaitingSize [
	"Answer how many bytes may wait to be written."

	^ maximumWaitingSize ifNil: [ maximumMessageSize * 4 ]
]

{ #category : 'accessing' }
YWebSocket >> maximumWaitingSize: anInteger [

	maximumWaitingSize := anInteger
]

{ #category : 'reading' }
YWebSocket >> nextByte [

	^ stream next ifNil: [ ConnectionClosed signal ]
]

{ #category : 'reading' }
YWebSocket >> nextBytes: anInteger [
	"A SocketStream reads into its buffer, which grows to the size of the largest piece and never shrinks. So I ask only for small pieces."

	| bytes size |
	bytes := ByteArray new: anInteger.
	size := YFrameWriter sizeOfPiece.
	1 to: anInteger by: size do: [ :start |
			| count |
			count := size min: anInteger - start + 1.
			(stream readInto: bytes startingAt: start count: count) < count ifTrue: [ ConnectionClosed signal ] ].
	^ bytes
]

{ #category : 'reading' }
YWebSocket >> nextFrameUpTo: anInteger [

	| first second size mask body |
	first := self waitForByte ifNil: [ ^ nil ].
	second := self nextByte.
	size := second bitAnd: 127.
	(first bitAnd: 8) = 0
		ifTrue: [
				size := self nextSizeFrom: size.
				size > anInteger ifTrue: [
						self closeWith: 4413 reason: 'The message is too large'.
						^ nil ] ]
		ifFalse: [ "What controls the connection is short"
				size > 125 ifTrue: [
						self closeWith: 1002 reason: 'A control frame is too large'.
						^ nil ] ].
	second > 127 ifTrue: [ mask := self nextBytes: 4 ].
	body := self nextBytes: size.
	mask ifNotNil: [ 1 to: size do: [ :index | body at: index put: ((body at: index) bitXor: (mask at: (index - 1 bitAnd: 3) + 1)) ] ].
	^ ZnWebSocketFrame new
		  opcode: (first bitAnd: 15);
		  final: first > 127;
		  body: body;
		  yourself
]

{ #category : 'reading' }
YWebSocket >> nextMessage [
	"Answer the bytes of the next message, or nil when the connection ended, also without a word."

	^ [ self readMessage ]
		  on: NetworkError , PrimitiveFailed
		  do: [ :error | nil ]
]

{ #category : 'reading' }
YWebSocket >> nextSizeFrom: anInteger [
	"Answer the size of a frame. The numbers 126 and 127 say that it is in the next 2 or 8 bytes."

	anInteger = 126 ifTrue: [ ^ (self nextBytes: 2) asInteger ].
	anInteger = 127 ifTrue: [ ^ (self nextBytes: 8) asInteger ].
	^ anInteger
]

{ #category : 'initialize-release' }
YWebSocket >> onStream: aSocketStream [
	"One process reads from the socket while another one writes, which a YSocket bears."

	YSocket adoptInstance: aSocketStream socket.
	super onStream: aSocketStream.
	aSocketStream binary.
	aSocketStream autoFlush: true.
	aSocketStream timeout: 30.
	writer := YFrameWriter on: aSocketStream
]

{ #category : 'private' }
YWebSocket >> readFrame [

	^ self readFrameUpTo: maximumMessageSize
]

{ #category : 'reading' }
YWebSocket >> readFrameUpTo: anInteger [
	"Answer the next frame with a part of a message, or nil when the connection ends. Those that keep the connection alive are answered here."

	[ isEnding ] whileFalse: [
			| frame |
			frame := self nextFrameUpTo: anInteger.
			frame ifNil: [ ^ nil ].
			isAlive := true.
			frame isControl ifFalse: [ ^ frame ].
			self handleControlFrame: frame ].
	^ nil
]

{ #category : 'protocol' }
YWebSocket >> readMessage [
	"Answer the bytes of the next message, or nil when the connection ended before there was one."

	| frame parts size |
	size := 0.
	parts := OrderedCollection new.
	[
		frame := self readFrameUpTo: maximumMessageSize - size.
		frame ifNil: [ ^ nil ].
		frame isText ifTrue: [
				self closeWith: 1003 reason: 'Only messages of bytes are understood'.
				^ nil ].
		"The first part names the kind of the message, and only the first."
		frame isContinuation = parts isEmpty ifTrue: [
				self closeWith: 1002 reason: 'A part of a message is missing'.
				^ nil ].
		parts add: frame body.
		size := size + frame size.
		frame isFinal ] whileFalse.
	^ parts size = 1
		  ifTrue: [ parts first ]
		  ifFalse: [ ByteArray new: size streamContents: [ :output | parts do: [ :each | output nextPutAll: each ] ] ]
]

{ #category : 'running' }
YWebSocket >> refuseWith: anInteger reason: aString [
	"End the connection before it began."

	self closeWith: anInteger reason: aString.
	self runWith: [ :bytes |  ]
]

{ #category : 'reading' }
YWebSocket >> rest [
	"Wait for the next message, or the end. nextMessage waits too, but many methods deep, and what they hold gets old before it goes on. A server with a thousand connections then has to look through all its memory every few seconds to be rid of it."

	self hasNothingToRead ifFalse: [ ^ self ].
	[ stream socket isSilentFor: stream timeout ] whileTrue: [ self askWhetherAlive ifFalse: [ ^ self break ] ]
]

{ #category : 'protocol' }
YWebSocket >> runWith: aBlock [
	"Evaluate aBlock with the bytes of each message until the connection ends. An error in aBlock ends it too, and goes to the sender."

	| message |
	[
		[
			self rest.
			(message := self nextMessage) isNil ] whileFalse: [ aBlock value: message ] ] ensure: [
			self finish.
			writer stop ]
]

{ #category : 'private' }
YWebSocket >> sendFrame: aFrame [
	"The one who sends hears nothing of a connection that broke. The one who reads finds out."

	writer waitingSize + aFrame size > self maximumWaitingSize ifTrue: [ ^ self break ].
	aFrame masked: self isClient.
	[ writer write: aFrame failing: [ self break ] ]
		on: NetworkError , PrimitiveFailed
		do: [ :error | self break ]
]

{ #category : 'private' }
YWebSocket >> shortened: aByteArray [
	"A reason has a place of 123 bytes. No character may be cut in two."

	| size |
	aByteArray size <= 123 ifTrue: [ ^ aByteArray ].
	size := 123.
	[ (aByteArray at: size + 1) between: 128 and: 191 ] whileTrue: [ size := size - 1 ].
	^ aByteArray first: size
]

{ #category : 'accessing' }
YWebSocket >> silence [
	"Answer how many milliseconds I have been waiting to hear whether the other end is still there. It is 0 when I did not ask, when it answered, and when the connection is about to end."

	^ (isAlive or: [ isEnding ])
		  ifTrue: [ 0 ]
		  ifFalse: [ Time millisecondsSince: askedAt ]
]

{ #category : 'accessing' }
YWebSocket >> timeout: anInteger [
	"After so many seconds without a message I ask whether the other end is there."

	stream timeout: anInteger
]

{ #category : 'reading' }
YWebSocket >> waitForByte [
	"Answer the first byte of a frame, or nil when the other end is gone."

	[
		[ ^ stream next ifNil: [ ConnectionClosed signal ] ]
			on: ConnectionTimedOut
			do: [ :error | self askWhetherAlive ifFalse: [ ^ nil ] ] ] repeat
]
