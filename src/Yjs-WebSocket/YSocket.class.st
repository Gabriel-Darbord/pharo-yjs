"
I am a socket on which one process reads while another one writes.

On Linux the virtual machine remembers only one thing that a socket waits for. When the network is full and the writer waits for space, a reader that begins to wait for data takes its place. Then nobody tells the writer that there is space again, and it waits until its time is over, although the other end reads. In the same way a writer takes the place of a reader.

So my writer does not count on being told. While it waits, it tries again after a short time, which grows as long as nothing goes out, and lets the reader look for data too.

An open socket becomes one of mine with `YSocket adoptInstance: aSocket`. So I can have no variables of my own.
"
Class {
	#name : 'YSocket',
	#superclass : 'Socket',
	#category : 'Yjs-WebSocket-Sockets',
	#package : 'Yjs-WebSocket',
	#tag : 'Sockets'
}

{ #category : 'private' }
YSocket class >> makeRoomFor: anInteger [
	"Let the virtual machine know the semaphores of so many more sockets. It has a table for them, with 256 places at first, and an image fails to open a socket when the table is full. Pharo advises to choose the size when the image starts, because a signal may be lost while the table is copied. Only a signal from another thread can be lost so: those of the sockets come from the thread that copies."

	| objects missing size |
	size := Smalltalk vm maxExternalSemaphores ifNil: [ ^ self ].
	objects := Smalltalk externalObjects.
	missing := anInteger * self semaphoresOfOne - (objects count: [ :each | each isNil ]).
	missing > 0 ifFalse: [ ^ self ].
	"The image takes 20 places at a time"
	missing := objects size + missing + 20.
	missing > self maximumOfSemaphores ifTrue: [ NetworkError signal: 'There is no place for more sockets' ].
	missing > size ifTrue: [ Smalltalk vm maxExternalSemaphoresSilently: missing ]
]

{ #category : 'private' }
YSocket class >> maximumOfSemaphores [
	"Answer how many places the virtual machine can have."

	^ 65535
]

{ #category : 'private' }
YSocket class >> semaphoresOfOne [
	"Answer how many semaphores a socket has: one for the connection, one to read and one to write."

	^ 3
]

{ #category : 'receiving' }
YSocket >> isSilentFor: aNumber [
	"Wait until something happens, after dataAvailable said that there is nothing to read: only then the virtual machine tells of it. Answer whether nothing happened for so many seconds."

	readSemaphore ifNil: [ ^ false ].
	^ readSemaphore waitTimeoutMilliseconds: (aNumber * 1000) truncated
]

{ #category : 'private' }
YSocket >> retryDelayAfter: anInteger [
	"Answer how many milliseconds I wait for space, when I waited anInteger before. A reader that is fast makes space at once, and one that sleeps should cost nothing."

	^ anInteger * 2 min: 20
]

{ #category : 'sending' }
YSocket >> sendAtOnce: aByteArray [
	"Answer how many of the bytes the network took. I do not wait for it. None go out when the connection is over. When the network is full, the virtual machine waits for space, and on Linux it may forget the reader then. So the reader has to look again."

	| sent |
	self isConnected ifFalse: [ ^ 0 ].
	sent := self
		        primSocket: socketHandle
		        sendData: aByteArray
		        startIndex: 1
		        count: aByteArray size.
	sent = 0 ifTrue: [ readSemaphore signal ].
	^ sent
]

{ #category : 'sending' }
YSocket >> sendSomeData: aByteArray startIndex: startIndex count: count for: aNumber [
	"Answer how many of the bytes went out, at least one. When none can go out for so many seconds, the time is over."

	| start delay sent |
	start := Time millisecondClockValue.
	delay := 1.
	[
		self isConnected ifFalse: [ ConnectionClosed signal: 'The connection ended while I was sending' ].
		sent := self
			        primSocket: socketHandle
			        sendData: aByteArray
			        startIndex: startIndex
			        count: count.
		sent > 0 ] whileFalse: [
			(Time millisecondsSince: start) > (aNumber * 1000) ifTrue: [ ConnectionTimedOut signal: 'The other end does not read' ].
			writeSemaphore waitTimeoutMilliseconds: delay.
			delay := self retryDelayAfter: delay.
			readSemaphore signal ].
	^ sent
]
