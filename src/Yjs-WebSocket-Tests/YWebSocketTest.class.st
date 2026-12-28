"
I test how the bytes of a WebSocket are read and written, on a stream in memory.
"
Class {
	#name : 'YWebSocketTest',
	#superclass : 'TestCase',
	#category : 'Yjs-WebSocket-Tests',
	#package : 'Yjs-WebSocket-Tests'
}

{ #category : 'running' }
YWebSocketTest >> connectedPair [
	"Answer two WebSockets that are connected to each other."

	^ self connectedPairOn: ZdcSocketStream
]

{ #category : 'running' }
YWebSocketTest >> connectedPairOn: aClass [
	"Answer two WebSockets that are connected to each other, each on a stream of aClass."

	| listener client server |
	listener := Socket newTCP.
	client := Socket newTCP.
	server := [
		          listener listenOn: 0 backlogSize: 5 interface: #[ 127 0 0 1 ].
		          client connectTo: #[ 127 0 0 1 ] port: listener localPort.
		          listener waitForAcceptFor: 5 ] ensure: [ listener destroy ].
	^ {
		  server.
		  client } collect: [ :each | YWebSocket onStream: (aClass on: each) ]
]

{ #category : 'running' }
YWebSocketTest >> read: aByteArray [
	"Answer the messages in some bytes, and the socket that read them."

	| socket messages |
	socket := YConnectionInMemory webSocketOn: aByteArray.
	socket maximumMessageSize: 70000.
	messages := OrderedCollection new.
	[ [ socket isEnding ] whileFalse: [ socket readMessage ifNotNil: [ :bytes | messages add: bytes ] ] ]
		on: ConnectionClosed
		do: [ :error |  ].
	^ {
		  messages asArray.
		  socket }
]

{ #category : 'tests' }
YWebSocketTest >> testBrokenFrames [

	self assert: (self read: #[ 129 1 65 ]) last closeCode equals: 1003.
	self assert: (self read: #[ 128 1 65 ]) last closeCode equals: 1002.
	self assert: (self read: #[ 2 1 65 130 1 65 ]) last closeCode equals: 1002.
	self assert: (self read: #[ 137 126 1 1 ]) last closeCode equals: 1002.
	self assert: (self read: #[ 130 5 1 1 ]) last closeCode equals: 1006.
	self assert: (self read: #[  ]) last closeCode equals: 1006
]

{ #category : 'tests' }
YWebSocketTest >> testCloseFrame [

	| socket |
	socket := (self read: #[ 136 4 17 48 110 111 ]) last.
	self assert: socket closeCode equals: 4400.
	self assert: socket closeReason equals: 'no'
]

{ #category : 'tests' }
YWebSocketTest >> testLargeMessageLeavesNoLargeBuffer [
	"The stream of Zinc's server keeps its buffers as large as the largest piece that went through them."

	| pair body streams |
	pair := self connectedPairOn: SocketStream.
	streams := pair collect: [ :each | each instVarNamed: #stream ].
	body := ByteArray new: 1000000.
	1 to: body size do: [ :index | body at: index put: index \\ 251 ].
	{
		pair.
		pair reversed } do: [ :each |
			each first sendBytes: body.
			self assert: each last nextMessage equals: body ].
	streams do: [ :each |
			self assert: (each instVarNamed: #outBuffer) size <= 16384.
			self assert: (each instVarNamed: #inBuffer) size <= 16384 ].
	pair do: [ :each | each break ]
]

{ #category : 'tests' }
YWebSocketTest >> testLongMessages [

	| body |
	body := ByteArray new: 300 withAll: 5.
	self assert: (self read: #[ 130 126 1 44 ] , body) first equals: { body }.
	body := ByteArray new: 70000 withAll: 5.
	self assert: (self read: #[ 130 127 0 0 0 0 0 1 17 112 ] , body) first equals: { body }
]

{ #category : 'tests' }
YWebSocketTest >> testLongReasonIsCutBetweenCharacters [

	| reason |
	reason := YWebSocket new shortened: ('a' , (String new: 100 withAll: (Character value: 233))) utf8Encoded.
	self assert: reason size equals: 123.
	self assert: reason utf8Decoded size equals: 62.
	reason := YWebSocket new shortened: (String new: 100 withAll: (Character value: 233)) utf8Encoded.
	self assert: reason size equals: 122
]

{ #category : 'tests' }
YWebSocketTest >> testMaskedMessage [

	self assert: (self read: #[ 130 131 1 2 3 4 1 2 3 ]) first equals: #( #[ 0 0 0 ] )
]

{ #category : 'tests' }
YWebSocketTest >> testOnlyAFullNetworkNeedsAWriter [
	"What goes out at once needs no process, and the messages keep their order when some of them must wait."

	| pair writer sizes arrived end |
	pair := self connectedPair.
	pair first maximumWaitingSize: 200000000.
	writer := pair first instVarNamed: #writer.
	sizes := (1 to: 60) collect: [ :index |
			         index even
				         ifTrue: [ 1000000 ]
				         ifFalse: [ index ] ].
	arrived := OrderedCollection new.
	end := Semaphore new.
	[
		pair first sendBytes: #[ 1 ].
		self assert: (writer waitUntilEmptyFor: 0).
		sizes do: [ :each | pair first sendBytes: (ByteArray new: each) ].
		self assert: writer waitingSize > 0.
		self deny: (writer waitUntilEmptyFor: 0).
		[
			pair last runWith: [ :bytes |
					arrived add: bytes size.
					arrived size = 61 ifTrue: [ end signal ] ] ] fork.
		self assert: (writer waitUntilEmptyFor: 20000).
		self assert: writer waitingSize equals: 0.
		end waitTimeoutSeconds: 20.
		self assert: arrived asArray equals: #( 1 ) , sizes ] ensure: [
			writer stop.
			pair do: [ :each | each break ] ]
]

{ #category : 'tests' }
YWebSocketTest >> testParts [

	self assert: (self read: #[ 2 1 7 137 0 0 2 8 9 128 0 130 1 1 ]) first equals: #( #[ 7 8 9 ] #[ 1 ] )
]

{ #category : 'tests' }
YWebSocketTest >> testReaderHearsWhileTheNetworkIsFull [
	"The reader rests, and then the network takes nothing more from the same socket. On Linux the virtual machine then waits for space alone."

	| pair stream arrived |
	pair := self connectedPair.
	stream := pair first instVarNamed: #stream.
	arrived := Semaphore new.
	[
		[ pair first runWith: [ :bytes | arrived signal ] ] fork.
		pair last sendBytes: #[ 1 ].
		self deny: (arrived waitTimeoutSeconds: 5).
		[ (stream sendAtOnce: (ByteArray new: 100000)) = 0 ] whileFalse.
		pair last sendBytes: #[ 2 ].
		self deny: (arrived waitTimeoutSeconds: 5) ] ensure: [ pair do: [ :each | each break ] ]
]

{ #category : 'tests' }
YWebSocketTest >> testSilentEndIsAskedAndLeft [
	"The other end is there but does not answer. It is asked once, and then the connection ends."

	| pair start |
	pair := self connectedPair.
	[
		pair first timeout: 0.1.
		start := Time millisecondClockValue.
		pair first runWith: [ :bytes |  ].
		self assert: (Time millisecondsSince: start) >= 200.
		self assert: pair first closeCode equals: 1006.
		self assert: (pair last nextFrameUpTo: 100) isPing ] ensure: [ pair do: [ :each | each break ] ]
]

{ #category : 'tests' }
YWebSocketTest >> testSizesAroundTheLimits [
	"Up to 125 the size is in one byte, up to 65535 in two more, and beyond in eight."

	{
		(125 -> #[ 130 125 ]).
		(126 -> #[ 130 126 0 126 ]).
		(127 -> #[ 130 126 0 127 ]).
		(128 -> #[ 130 126 0 128 ]).
		(65535 -> #[ 130 126 255 255 ]).
		(65536 -> #[ 130 127 0 0 0 0 0 1 0 0 ]) } do: [ :each |
			| body |
			body := ByteArray new: each key withAll: 5.
			self assert: (self read: each value , body) first equals: { body } ]
]

{ #category : 'tests' }
YWebSocketTest >> testTooLargeMessage [
	"It is refused before its bytes are read."

	| socket |
	socket := (self read: #[ 130 127 0 0 0 0 0 1 17 113 ]) last.
	self assert: socket closeCode equals: 4413.
	socket := (self read: #[ 2 127 0 0 0 0 0 1 17 112 ] , (ByteArray new: 70000) , #[ 128 1 ]) last.
	self assert: socket closeCode equals: 4413
]

{ #category : 'tests' }
YWebSocketTest >> testTooMuchWaits [
	"Nobody reads. The connection ends before the server has no memory left."

	| pair |
	pair := self connectedPair.
	pair first maximumWaitingSize: 5000000.
	[
		20 timesRepeat: [ pair first isEnding ifFalse: [ pair first sendBytes: (ByteArray new: 1000000) ] ].
		self assert: pair first isEnding.
		self deny: pair first isConnected ] ensure: [ pair do: [ :each | each break ] ]
]

{ #category : 'tests' }
YWebSocketTest >> testWaitForSpaceGrows [
	"A large document would wait too long for a reader that is fast, and one that sleeps would cost too much."

	| delays |
	delays := OrderedCollection with: 1.
	6 timesRepeat: [ delays addLast: (YSocket basicNew retryDelayAfter: delays last) ].
	self assert: delays asArray equals: #( 1 2 4 8 16 20 20 )
]

{ #category : 'tests' }
YWebSocketTest >> testWriterAndReaderWaitTogether [
	"The one who gets the large messages rests now and then, so that the network is full, and writes small messages all the time. On Linux a plain socket stops here."

	| pair count arrived writing |
	pair := self connectedPair.
	pair first maximumWaitingSize: 200000000.
	count := 0.
	arrived := Semaphore new.
	[
		[ pair first runWith: [ :bytes |  ] ] fork.
		[
			pair last runWith: [ :bytes |
					count := count + 1.
					count \\ 5 = 0 ifTrue: [ 50 milliSeconds wait ].
					count = 100 ifTrue: [ arrived signal ] ] ] fork.
		writing := [
			           [
				           pair last sendBytes: #[ 1 2 3 ].
				           1 milliSeconds wait ] repeat ] fork.
		100 timesRepeat: [ pair first sendBytes: (ByteArray new: 1000000) ].
		arrived waitTimeoutSeconds: 20.
		self assert: count equals: 100 ] ensure: [
			writing ifNotNil: [ writing terminate ].
			pair do: [ :each | each break ] ]
]
