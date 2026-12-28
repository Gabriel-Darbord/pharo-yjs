"
I write the frames of one YWebSocket, so that nobody who sends has to wait for a slow network.

What the network takes at once goes out in the process of the sender. Nearly all the messages are small and go this way. When the network is full, the rest waits, and a process of mine writes it. It ends when nothing waits any more, so that a connection that is idle has none. A server with many connections would else wake a process for each message to each of them.

- `waitingSize` is the number of bytes that wait, without those of the frame headers.
- `emptied` is a semaphore of somebody who waits until all is written, or nil.
"
Class {
	#name : 'YFrameWriter',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'mutex',
		'waiting',
		'waitingSize',
		'process',
		'emptied'
	],
	#category : 'Yjs-WebSocket-Sockets',
	#package : 'Yjs-WebSocket',
	#tag : 'Sockets'
}

{ #category : 'constants' }
YFrameWriter class >> maximumSizeAtOnce [
	"A larger frame goes to the process. It would not go out in one piece, and its rest would be a copy for each connection."

	^ 16 * 1024
]

{ #category : 'instance creation' }
YFrameWriter class >> on: aSocketStream [

	^ self new
		  setStream: aSocketStream;
		  yourself
]

{ #category : 'constants' }
YFrameWriter class >> sizeOfPiece [
	"Answer how many bytes of a frame the stream gets at once. The buffer of a SocketStream begins with the same size."

	^ 4 * 1024
]

{ #category : 'initialization' }
YFrameWriter >> initialize [

	super initialize.
	mutex := Semaphore forMutualExclusion.
	waiting := OrderedCollection new.
	waitingSize := 0
]

{ #category : 'private' }
YFrameWriter >> keep: aBlock size: anInteger failing: failureBlock [

	waiting addLast: anInteger -> aBlock.
	waitingSize := waitingSize + anInteger.
	process ifNil: [
		process := [ self writeWaitingFailing: failureBlock ] forkAt: Processor activePriority named: 'WebSocket writer' ]
]

{ #category : 'writing' }
YFrameWriter >> nextPut: aByte [
	"For a frame that writes itself."

	stream nextPut: aByte
]

{ #category : 'writing' }
YFrameWriter >> nextPutAll: aByteArray [
	"For a frame that writes itself. A SocketStream copies what it writes to its buffer, which grows to the size of the largest piece and never shrinks. Such a large buffer also makes the image collect all its garbage at once. So the stream only gets small pieces."

	| size |
	size := self class sizeOfPiece.
	1 to: aByteArray size by: size do: [ :start |
	stream next: (size min: aByteArray size - start + 1) putAll: aByteArray startingAt: start ]
]

{ #category : 'private' }
YFrameWriter >> nextWaiting [
	"Answer what my process has to write next. When there is nothing, the process ends."

	^ mutex critical: [
			  waiting isEmpty
				  ifFalse: [ waiting removeFirst ]
				  ifTrue: [
						  process := nil.
						  emptied ifNotNil: [ emptied signal ].
						  nil ] ]
]

{ #category : 'initialization' }
YFrameWriter >> setStream: aSocketStream [

	stream := aSocketStream
]

{ #category : 'writing' }
YFrameWriter >> stop [
	"What still waits is not written."

	process ifNotNil: [ :writer | writer terminate ]
]

{ #category : 'writing' }
YFrameWriter >> waitUntilEmptyFor: milliseconds [
	"Answer whether all is written before the time is over."

	mutex critical: [
			process ifNil: [ ^ true ].
			emptied := Semaphore new ].
	emptied waitTimeoutMilliseconds: milliseconds.
	^ process isNil
]

{ #category : 'accessing' }
YFrameWriter >> waitingSize [

	^ waitingSize
]

{ #category : 'writing' }
YFrameWriter >> write: aFrame failing: aBlock [
	"Write the frame after those before it. Evaluate aBlock when the connection breaks while my process writes."

	mutex critical: [
			(process isNil and: [ aFrame size <= self class maximumSizeAtOnce ])
				ifTrue: [
						| rest |
						rest := self writeAtOnce: aFrame.
						rest ifNotEmpty: [ self keep: [ self nextPutAll: rest ] size: rest size failing: aBlock ] ]
				ifFalse: [ self keep: [ self writeFrame: aFrame ] size: aFrame size failing: aBlock ] ]
]

{ #category : 'private' }
YFrameWriter >> writeAtOnce: aFrame [
	"Answer the bytes that the network did not take."

	| bytes |
	bytes := ByteArray new: aFrame size + 14 streamContents: [ :output | aFrame writeOn: output ].
	^ bytes allButFirst: (stream sendAtOnce: bytes)
]

{ #category : 'private' }
YFrameWriter >> writeFrame: aFrame [
	"The body of a masked frame comes byte by byte, and needs no pieces."

	aFrame writeOn: (aFrame isMasked
			 ifTrue: [ stream ]
			 ifFalse: [ self ])
]

{ #category : 'private' }
YFrameWriter >> writeWaitingFailing: aBlock [
	"When the connection breaks, I stay as I am: nothing goes out any more."

	[
		| next |
		[ (next := self nextWaiting) isNil ] whileFalse: [
				next value value.
				waiting isEmpty ifTrue: [ stream flush ].
				mutex critical: [ waitingSize := waitingSize - next key ] ] ]
		on: NetworkError , PrimitiveFailed
		do: [ :error | aBlock value ]
]
