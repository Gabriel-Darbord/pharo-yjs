"
I am a socket on which one process reads while another one writes.

On Linux the virtual machine remembers only one thing that a socket waits for. When the network is full and the writer waits for space, a reader that begins to wait for data takes its place. Then nobody tells the writer that there is space again, and it waits until its time is over, although the other end reads. In the same way a writer takes the place of a reader.

So my writer does not count on being told. While it waits, it tries again after a short time, and lets the reader look for data too.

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
YSocket >> retryDelay [
	"Answer how many milliseconds I wait for space before I try again."

	^ 20
]

{ #category : 'sending' }
YSocket >> sendSomeData: aByteArray startIndex: startIndex count: count for: aNumber [
	"Answer how many of the bytes went out, at least one. When none can go out for so many seconds, the time is over."

	| start sent |
	start := Time millisecondClockValue.
	[
		self isConnected ifFalse: [ ConnectionClosed signal: 'The connection ended while I was sending' ].
		sent := self
			        primSocket: socketHandle
			        sendData: aByteArray
			        startIndex: startIndex
			        count: count.
		sent > 0 ] whileFalse: [
			(Time millisecondsSince: start) > (aNumber * 1000) ifTrue: [ ConnectionTimedOut signal: 'The other end does not read' ].
			writeSemaphore waitTimeoutMilliseconds: self retryDelay.
			readSemaphore signal ].
	^ sent
]
